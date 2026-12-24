// Finds the bank G/L row of each payment in a document that holds several payments of one vendor or customer.
// Every document is read once, so a receipt with hundreds of payments costs the same per payment as a small one.
codeunit 80211 "BA Document Payments"
{
    Permissions = tabledata "Vendor Ledger Entry" = R,
        tabledata "Cust. Ledger Entry" = R,
        tabledata "G/L Entry" = R;

    procedure IsSharedDocument(IsCustomer: Boolean; LedgerEntryNo: Integer; SourceNo: Code[20]; DocumentNo: Code[20]; TransactionNo: Integer): Boolean
    var
        LedgerEntryNos: List of [Integer];
        EntryNo: Integer;
        Shared: Boolean;
    begin
        if not SharedDocuments.ContainsKey(LedgerEntryNo) then begin
            LedgerEntryNos := GetLedgerEntryNos(IsCustomer, SourceNo, DocumentNo, TransactionNo);
            foreach EntryNo in LedgerEntryNos do
                SharedDocuments.Set(EntryNo, LedgerEntryNos.Count() > 1);
            if LedgerEntryNos.Count() > 1 then
                FindBalancingEntries(IsCustomer, SourceNo, DocumentNo, TransactionNo, LedgerEntryNos);
        end;
        if SharedDocuments.Get(LedgerEntryNo, Shared) then
            exit(Shared);
        exit(false);
    end;

    // -1, which matches no G/L entry, when the payment has no bank row of its own.
    procedure GetOwnBalancingEntryNo(LedgerEntryNo: Integer): Integer
    begin
        if OwnBalancingEntryNos.ContainsKey(LedgerEntryNo) then
            exit(OwnBalancingEntryNos.Get(LedgerEntryNo));
        exit(-1);
    end;

    // BC posts the receivables or payables rows first and then, in the same order, one bank row for each payment,
    // or fewer when one journal line paid several invoices or one row covers them all.
    local procedure FindBalancingEntries(IsCustomer: Boolean; SourceNo: Code[20]; DocumentNo: Code[20]; TransactionNo: Integer; LedgerEntryNos: List of [Integer])
    var
        GLEntry: Record "G/L Entry";
        BalancingEntryNos: List of [Integer];
        Index: Integer;
    begin
        GLEntry.SetCurrentKey("Transaction No.");
        GLEntry.SetLoadFields("Entry No.");
        GLEntry.SetRange("Transaction No.", TransactionNo);
        GLEntry.SetRange("Document No.", DocumentNo);
        if IsCustomer then
            GLEntry.SetRange("Bal. Account Type", GLEntry."Bal. Account Type"::Customer)
        else
            GLEntry.SetRange("Bal. Account Type", GLEntry."Bal. Account Type"::Vendor);
        GLEntry.SetRange("Bal. Account No.", SourceNo);
        if GLEntry.FindSet() then
            repeat
                BalancingEntryNos.Add(GLEntry."Entry No.");
            until GLEntry.Next() = 0;
        if BalancingEntryNos.Count() <> LedgerEntryNos.Count() then
            exit;
        for Index := 1 to LedgerEntryNos.Count() do
            OwnBalancingEntryNos.Set(LedgerEntryNos.Get(Index), BalancingEntryNos.Get(Index));
    end;

    local procedure GetLedgerEntryNos(IsCustomer: Boolean; SourceNo: Code[20]; DocumentNo: Code[20]; TransactionNo: Integer) EntryNos: List of [Integer]
    var
        VendorLedgerEntry: Record "Vendor Ledger Entry";
        CustLedgerEntry: Record "Cust. Ledger Entry";
    begin
        if IsCustomer then begin
            CustLedgerEntry.SetCurrentKey("Transaction No.");
            CustLedgerEntry.SetLoadFields("Entry No.");
            CustLedgerEntry.SetRange("Transaction No.", TransactionNo);
            CustLedgerEntry.SetRange("Document No.", DocumentNo);
            CustLedgerEntry.SetRange("Customer No.", SourceNo);
            if CustLedgerEntry.FindSet() then
                repeat
                    EntryNos.Add(CustLedgerEntry."Entry No.");
                until CustLedgerEntry.Next() = 0;
            exit;
        end;
        VendorLedgerEntry.SetCurrentKey("Transaction No.");
        VendorLedgerEntry.SetLoadFields("Entry No.");
        VendorLedgerEntry.SetRange("Transaction No.", TransactionNo);
        VendorLedgerEntry.SetRange("Document No.", DocumentNo);
        VendorLedgerEntry.SetRange("Vendor No.", SourceNo);
        if VendorLedgerEntry.FindSet() then
            repeat
                EntryNos.Add(VendorLedgerEntry."Entry No.");
            until VendorLedgerEntry.Next() = 0;
    end;

    var
        SharedDocuments: Dictionary of [Integer, Boolean];
        OwnBalancingEntryNos: Dictionary of [Integer, Integer];
}
