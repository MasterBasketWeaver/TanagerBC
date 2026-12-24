permissionset 80200 "BA Factor Comp. Mgt."
{
    Assignable = true;
    Caption = 'Factor Company Mgt. Permissions';
    Permissions = table "BA Transaction No. Repair" = X,
        tabledata "BA Transaction No. Repair" = RIMD,
        report "BA Export Elec Payments" = X,
        codeunit "BA Subscribers" = X,
        codeunit "BA Single Instance" = X,
        codeunit "BA Install" = X,
        codeunit "BA Populate Entry Load Nos." = X,
        codeunit "BA Upgrade" = X,
        codeunit "BA Repair Transaction Nos." = X,
        codeunit "BA Load No. Mgt." = X,
        codeunit "BA Applied Load Nos." = X,
        codeunit "BA Document Payments" = X,
        codeunit "BA Load No. Corrections" = X,
        table "BA Load No. Correction" = X,
        tabledata "BA Load No. Correction" = RIMD,
        page "BA Cust. Ledger Entries API" = X,
        page "BA Vendor Ledger Entries API" = X,
        page "BA Sales Invoice Headers API" = X,
        page "BA Sales Cr. Memo Headers API" = X,
        page "BA Purch. Inv. Headers API" = X,
        page "BA Purch. Cr. Memo Headers API" = X,
        page "BA Load No. Correction API" = X,
        codeunit "BA Fill Payment Load Nos." = X,
        codeunit "BA Rebuild Multi-Load Nos." = X,
        table "BA Payment Load No. Fill" = X,
        tabledata "BA Payment Load No. Fill" = RIMD,
        page "BA Payment Load No. Fill API" = X;
}