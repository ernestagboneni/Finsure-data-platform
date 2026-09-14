 # Security Review

 ## Objective 
    The objective of this document is to evident the steps and process taken to identify stale user accounts, revoke their access, ensure only correct accounts exist, apply dynamic data masking to PII coulumns in their respective tables.

 ## Steps

 - [ ] Identify stale accounts: A list of database users and their roles was spooled. The list was checked against a list of current active employees to identify inactive users.  
 - [ ] Revoke stale accounts access: The identified inactive user had their access revoked on the database.
 - [ ] Ensure correct accounts exist only by validating the roles and their members.
 - [ ] Dynamic data masking was applied to columns with PII in accordance to the organistion policies.
  

 ## Findings

| ID | Severity | Finding                         | Recommendation            | Status |
|011| Critical |The user is not a current employee|Remove access on the system| Done|
|021| Critical |The user is not a current employee|Remove access on the system| Done|

 ## Sign-off

 - Reviewer:
 - Date:
 - Residual risks:
