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

    procedure GetAppliedVendorLoadNos(EntryNo: Integer; var LoadNos: List of [Code[20]]; var SeveralLoads: Boolean)
    var
        TempVendorLedgerEntry: Record "Vendor Ledger Entry" temporary;
        VendEntryApplyPostedEntries: Codeunit "VendEntry-Apply Posted Entries";
    begin
        VendEntryApplyPostedEntries.GetAppliedVendLedgerEntries(TempVendorLedgerEntry, EntryNo);
        if TempVendorLedgerEntry.FindSet() then
            repeat
                if TempVendorLedgerEntry."Entry No." <> EntryNo then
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

    procedure GetAppliedCustLoadNos(EntryNo: Integer; var LoadNos: List of [Code[20]]; var SeveralLoads: Boolean)
    var
        TempCustLedgerEntry: Record "Cust. Ledger Entry" temporary;
        CustEntryApplyPostedEntries: Codeunit "CustEntry-Apply Posted Entries";
    begin
        CustEntryApplyPostedEntries.GetAppliedCustLedgerEntries(TempCustLedgerEntry, EntryNo);
        if TempCustLedgerEntry.FindSet() then
            repeat
                if TempCustLedgerEntry."Entry No." <> EntryNo then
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
