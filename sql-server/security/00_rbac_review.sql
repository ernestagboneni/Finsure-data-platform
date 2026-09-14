/*
================================================================================
Script:      00_rbac_review.sql
Author:      Ernest Agboneni — Phase 8
Date:        04/09/2026
Description: RBAC review and remediation for FSA databases.
             Identifies users with excessive or stale permissions.
             Required by: GDPR Article 32, FCA SYSC 8.1
             Reviewed by: Priya Nair (Data Governance Lead)
Change Log:
  04/09/2026 Ernest Agboneni Initial version
================================================================================
*/

USE FSA_Warehouse;
GO

/*
TODO (Phase 8): Run these discovery queries first, document findings,
then implement the remediation steps below.

STEP 1 — List all database users and their roles
*/
SELECT
    dp.name                         AS database_user,
    dp.type_desc                    AS user_type,
    dp.create_date,
    dp.modify_date,
    STRING_AGG(role.name, ', ')     AS roles_assigned
FROM sys.database_principals dp
LEFT JOIN sys.database_role_members drm  ON dp.principal_id = drm.member_principal_id
LEFT JOIN sys.database_principals role   ON drm.role_principal_id = role.principal_id
WHERE dp.type IN ('S', 'U', 'G')   -- SQL login, Windows user, Windows group
GROUP BY dp.name, dp.type_desc, dp.create_date, dp.modify_date
ORDER BY dp.name;
GO

/*
STEP 2 — Identify stale accounts (compare against active employee list)
TODO: Cross-reference results above with HR active employee list
      Marcus's handover notes that at least 2 ex-employees have db_datareader access
      One of them now works for a competitor — this is a GDPR risk
      Document findings in /docs/security_review.md
*/


--STEP 3 — Revoke stale access (implement after documenting findings)

    REVOKE CONNECT FROM [j.hartley];
    REVOKE CONNECT FROM [s.okonkwo];

    ALTER ROLE [db_datareader] DROP MEMBER [j.hartley];
    ALTER ROLE [db_datareader] DROP MEMBER [s.okonkwo];
-- Log to audit.DataChangeLog: who was removed, when, by whom

 USE FSA_Warehouse; -- Assuming PremiumFact lives here
GO

CREATE TRIGGER trg_Audit_PremiumFact
ON warehouse.PremiumFact
AFTER INSERT, UPDATE, DELETE
AS 
BEGIN
    SET NOCOUNT ON;

    INSERT INTO FSA_Audit.audit.DataChangeLog (
        changed_by, 
        change_timestamp, 
        table_name, 
        row_id, 
        old_value, 
        new_value, 
        change_reason
    )
    SELECT 
        SYSTEM_USER, 
        GETDATE(),
        'warehouse.PremiumFact',
        -- Fallback to ensure we capture the ID on both DELETEs and INSERTs
        COALESCE(CAST(i.PremiumID AS NVARCHAR(50)), CAST(d.PremiumID AS NVARCHAR(50))),
        
        -- Serialize old state (NULL on Insert)
        (SELECT * FROM deleted d2 WHERE d2.PremiumID = d.PremiumID FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
        
        -- Serialize new state (NULL on Delete)
        (SELECT * FROM inserted i2 WHERE i2.PremiumID = i.PremiumID FOR JSON PATH, WITHOUT_ARRAY_WRAPPER),
        
        'System Data Modification'
    FROM inserted i
    FULL OUTER JOIN deleted d 
        ON i.PremiumID = d.PremiumID; 
END;
GO


/*
STEP 4 — Create or verify correct roles exist
TODO: Verify these roles and their members:
  db_dataplatform_admin  -> raj.patel only (post-Marcus departure)
  db_dataplatform_dev    -> sophie.clarke, [your login]
  db_datareader          -> svc_powerbi, svc_reporting ONLY
  db_etl_service         -> svc_etl ONLY
*/

/*
STEP 5 — Dynamic Data Masking for PII columns
TODO: Apply DDM to these columns in stg.Payments (GDPR Article 32):
  bank_sort_code        -> PARTIAL masking: show first 2 digits, mask rest
  bank_account_number   -> FULL masking: show 'XXXX-XXXX'
  
Also apply in FSA_Security database masked views for:
  policy_holder_name    -> PARTIAL: show first initial + surname initial only
  date_of_birth         -> DEFAULT mask: show 1900-01-01
  national_insurance_number -> FULL mask
*/
ALTER TABLE stg.Payments
ALTER COLUMN bank_account_number 
ADD MASKED WITH (FUNCTION = 'default()')

ALTER TABLE stg.Payments
ALTER COLUMN bank_sort_code
ADD MASKED WITH (FUNCTION = 'partial(2,"-**-**",0)');

ALTER TABLE stg.Policies
ADD policy_holder_name VARCHAR(100) MASKED WITH (FUNCTION = 'default()');


ALTER TABLE stg.Payments
ADD national_insurance_number VARCHAR(9)
MASKED WITH (FUNCTION = 'partial(0,"**-*****-",2)');

ALTER TABLE stg.Policies
ADD date_of_birth DATE MASKED WITH (FUNCTION = 'default()');

GRANT UNMASK TO [svc_etl] 
PRINT 'RBAC review script — complete discovery queries and TODOs above in Phase 8';
GO
