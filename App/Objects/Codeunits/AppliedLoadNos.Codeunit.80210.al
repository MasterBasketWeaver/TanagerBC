// The Load No. of a payment or refund: the one load of the entries it is applied to, blank when they name several.
codeunit 80210 "BA Applied Load Nos."
{
    Permissions = tabledata "Vendor Ledger Entry" = R,
        tabledata "Cust. Ledger Entry" = R,
        tabledata "Purch. Inv. Header" = R,
        tabledata "Purch. Cr. Memo Hdr." = R,
        tabledata "Sales Invoice Header" = R,
        tabledata "Sales Cr.Memo Header" = R;

    // A blank or document-number Load No. can hide a document that names several loads, so its lines are read then.
    procedure AddVendorEntryLoadNo(var VendorLedgerEntry: Record "Vendor Ledger Entry"; var LoadNos: List of [Code[20]]; var SeveralLoads: Boolean)
    var
        PurchInvHeader: Record "Purch. Inv. Header";
        PurchCrMemoHdr: Record "Purch. Cr. Memo Hdr.";
        LoadNo: Code[20];
        DocumentSeveralLoads: Boolean;
    begin
        LoadNo := PopulateEntryLoadNos.GetVendorLedgerEntryLoadNoValue(VendorLedgerEntry);
        if LoadNoMgt.IsStampedDocumentNo(LoadNo, VendorLedgerEntry."Document No.", '') then
            LoadNo := '';
        if LoadNo = '' then
            case VendorLedgerEntry."Document Type" of
                VendorLedgerEntry."Document Type"::Invoice:
                    if PurchInvHeader.Get(VendorLedgerEntry."Document No.") then
                        LoadNo := LoadNoMgt.ResolvePurchInvoiceLoadNo(PurchInvHeader, DocumentSeveralLoads);
                VendorLedgerEntry."Document Type"::"Credit Memo":
                    if PurchCrMemoHdr.Get(VendorLedgerEntry."Document No.") then
                        LoadNo := LoadNoMgt.ResolvePurchCrMemoLoadNo(PurchCrMemoHdr, DocumentSeveralLoads);
            end;
        if DocumentSeveralLoads then
            SeveralLoads := true;
        if (LoadNo <> '') and not LoadNos.Contains(LoadNo) then
            LoadNos.Add(LoadNo);
    end;

    // False when the entry is an invoice or credit memo, or when nothing it is applied to names a load.
    procedure GetAppliedVendorLoadNos(EntryNo: Integer; var LoadNos: List of [Code[20]]; var SeveralLoads: Boolean): Boolean
    var
        VendorLedgerEntry: Record "Vendor Ledger Entry";
        TempVendorLedgerEntry: Record "Vendor Ledger Entry" temporary;
        VendEntryApplyPostedEntries: Codeunit "VendEntry-Apply Posted Entries";
        DocumentNamesLoad: Boolean;
    begin
        Clear(LoadNos);
        SeveralLoads := false;
        if not VendorLedgerEntry.Get(EntryNo) then
            exit(false);
        if VendorLedgerEntry."Document Type" in [VendorLedgerEntry."Document Type"::Invoice, VendorLedgerEntry."Document Type"::"Credit Memo"] then
            exit(false);
        VendEntryApplyPostedEntries.GetAppliedVendLedgerEntries(TempVendorLedgerEntry, EntryNo);
        TempVendorLedgerEntry.SetFilter("Document Type", '%1|%2', TempVendorLedgerEntry."Document Type"::Invoice, TempVendorLedgerEntry."Document Type"::"Credit Memo");
        AddVendorEntryLoadNos(TempVendorLedgerEntry, EntryNo, LoadNos, SeveralLoads);
        DocumentNamesLoad := SeveralLoads or (LoadNos.Count() > 0);
        TempVendorLedgerEntry.SetFilter("Document Type", '<>%1&<>%2', TempVendorLedgerEntry."Document Type"::Invoice, TempVendorLedgerEntry."Document Type"::"Credit Memo");
        AddVendorEntryLoadNos(TempVendorLedgerEntry, EntryNo, LoadNos, SeveralLoads);
        if not SeveralLoads and (LoadNos.Count() = 0) then
            exit(false);
        // Applied only to payments or refunds: the entry's own load is as good as theirs.
        if not DocumentNamesLoad then
            AddVendorEntryLoadNo(VendorLedgerEntry, LoadNos, SeveralLoads);
        exit(true);
    end;

    local procedure AddVendorEntryLoadNos(var TempVendorLedgerEntry: Record "Vendor Ledger Entry" temporary; ExcludedEntryNo: Integer; var LoadNos: List of [Code[20]]; var SeveralLoads: Boolean)
    begin
        if TempVendorLedgerEntry.FindSet() then
            repeat
                if TempVendorLedgerEntry."Entry No." <> ExcludedEntryNo then
                    AddVendorEntryLoadNo(TempVendorLedgerEntry, LoadNos, SeveralLoads);
            until TempVendorLedgerEntry.Next() = 0;
    end;

    procedure IsPostedVendorDocument(VendorLedgerEntry: Record "Vendor Ledger Entry"): Boolean
    var
        PurchInvHeader: Record "Purch. Inv. Header";
        PurchCrMemoHdr: Record "Purch. Cr. Memo Hdr.";
    begin
        case VendorLedgerEntry."Document Type" of
            VendorLedgerEntry."Document Type"::Invoice:
                exit(PurchInvHeader.Get(VendorLedgerEntry."Document No."));
            VendorLedgerEntry."Document Type"::"Credit Memo":
                exit(PurchCrMemoHdr.Get(VendorLedgerEntry."Document No."));
        end;
        exit(false);
    end;

    // A blank or document-number Load No. can hide a document that names several loads, so its lines are read then.
    procedure AddCustEntryLoadNo(var CustLedgerEntry: Record "Cust. Ledger Entry"; var LoadNos: List of [Code[20]]; var SeveralLoads: Boolean)
    var
        SalesInvoiceHeader: Record "Sales Invoice Header";
        SalesCrMemoHeader: Record "Sales Cr.Memo Header";
        LoadNo: Code[20];
        DocumentSeveralLoads: Boolean;
    begin
        LoadNo := PopulateEntryLoadNos.GetCustLedgerEntryLoadNoValue(CustLedgerEntry);
        if LoadNoMgt.IsStampedDocumentNo(LoadNo, CustLedgerEntry."Document No.", '') then
            LoadNo := '';
        if LoadNo = '' then
            case CustLedgerEntry."Document Type" of
                CustLedgerEntry."Document Type"::Invoice:
                    if SalesInvoiceHeader.Get(CustLedgerEntry."Document No.") then
                        LoadNo := LoadNoMgt.ResolveSalesInvoiceLoadNo(SalesInvoiceHeader, DocumentSeveralLoads);
                CustLedgerEntry."Document Type"::"Credit Memo":
                    if SalesCrMemoHeader.Get(CustLedgerEntry."Document No.") then
                        LoadNo := LoadNoMgt.ResolveSalesCrMemoLoadNo(SalesCrMemoHeader, DocumentSeveralLoads);
            end;
        if DocumentSeveralLoads then
            SeveralLoads := true;
        if (LoadNo <> '') and not LoadNos.Contains(LoadNo) then
            LoadNos.Add(LoadNo);
    end;

    // False when the entry is an invoice or credit memo, or when nothing it is applied to names a load.
    procedure GetAppliedCustLoadNos(EntryNo: Integer; var LoadNos: List of [Code[20]]; var SeveralLoads: Boolean): Boolean
    var
        CustLedgerEntry: Record "Cust. Ledger Entry";
        TempCustLedgerEntry: Record "Cust. Ledger Entry" temporary;
        CustEntryApplyPostedEntries: Codeunit "CustEntry-Apply Posted Entries";
        DocumentNamesLoad: Boolean;
    begin
        Clear(LoadNos);
        SeveralLoads := false;
        if not CustLedgerEntry.Get(EntryNo) then
            exit(false);
        if CustLedgerEntry."Document Type" in [CustLedgerEntry."Document Type"::Invoice, CustLedgerEntry."Document Type"::"Credit Memo"] then
            exit(false);
        CustEntryApplyPostedEntries.GetAppliedCustLedgerEntries(TempCustLedgerEntry, EntryNo);
        TempCustLedgerEntry.SetFilter("Document Type", '%1|%2', TempCustLedgerEntry."Document Type"::Invoice, TempCustLedgerEntry."Document Type"::"Credit Memo");
        AddCustEntryLoadNos(TempCustLedgerEntry, EntryNo, LoadNos, SeveralLoads);
        DocumentNamesLoad := SeveralLoads or (LoadNos.Count() > 0);
        TempCustLedgerEntry.SetFilter("Document Type", '<>%1&<>%2', TempCustLedgerEntry."Document Type"::Invoice, TempCustLedgerEntry."Document Type"::"Credit Memo");
        AddCustEntryLoadNos(TempCustLedgerEntry, EntryNo, LoadNos, SeveralLoads);
        if not SeveralLoads and (LoadNos.Count() = 0) then
            exit(false);
        // Applied only to payments or refunds: the entry's own load is as good as theirs.
        if not DocumentNamesLoad then
            AddCustEntryLoadNo(CustLedgerEntry, LoadNos, SeveralLoads);
        exit(true);
    end;

    local procedure AddCustEntryLoadNos(var TempCustLedgerEntry: Record "Cust. Ledger Entry" temporary; ExcludedEntryNo: Integer; var LoadNos: List of [Code[20]]; var SeveralLoads: Boolean)
    begin
        if TempCustLedgerEntry.FindSet() then
            repeat
                if TempCustLedgerEntry."Entry No." <> ExcludedEntryNo then
                    AddCustEntryLoadNo(TempCustLedgerEntry, LoadNos, SeveralLoads);
            until TempCustLedgerEntry.Next() = 0;
    end;

    procedure IsPostedCustDocument(CustLedgerEntry: Record "Cust. Ledger Entry"): Boolean
    var
        SalesInvoiceHeader: Record "Sales Invoice Header";
        SalesCrMemoHeader: Record "Sales Cr.Memo Header";
    begin
        case CustLedgerEntry."Document Type" of
            CustLedgerEntry."Document Type"::Invoice:
                exit(SalesInvoiceHeader.Get(CustLedgerEntry."Document No."));
            CustLedgerEntry."Document Type"::"Credit Memo":
                exit(SalesCrMemoHeader.Get(CustLedgerEntry."Document No."));
        end;
        exit(false);
    end;

    procedure SingleLoadNo(var LoadNos: List of [Code[20]]; SeveralLoads: Boolean): Code[20]
    begin
        if SeveralLoads or (LoadNos.Count() <> 1) then
            exit('');
        exit(LoadNos.Get(1));
    end;

    // Nalashaa copies the last applied entry's Load No. to the applying entry through this buffer field.
    procedure ClearBufferLoadNo(var CVLedgerEntryBuffer: Record "CV Ledger Entry Buffer")
    var
        RecRef: RecordRef;
    begin
        RecRef.GetTable(CVLedgerEntryBuffer);
        if not RecRef.FieldExist(CVLedgerEntryBufferLoadNoFieldNo()) then
            exit;
        if Format(RecRef.Field(CVLedgerEntryBufferLoadNoFieldNo()).Value()) = '' then
            exit;
        RecRef.Field(CVLedgerEntryBufferLoadNoFieldNo()).Value('');
        RecRef.SetTable(CVLedgerEntryBuffer);
    end;

    local procedure CVLedgerEntryBufferLoadNoFieldNo(): Integer
    begin
        exit(70000);
    end;

    var
        LoadNoMgt: Codeunit "BA Load No. Mgt.";
        PopulateEntryLoadNos: Codeunit "BA Populate Entry Load Nos.";
}
