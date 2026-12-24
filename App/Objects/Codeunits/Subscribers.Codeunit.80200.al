codeunit 80200 "BA Subscribers"
{
    permissions = tabledata "Gen. Journal Line" = R,
        tabledata "Vendor Ledger Entry" = RM,
        tabledata "Cust. Ledger Entry" = RM,
        tabledata "Purch. Inv. Header" = R,
        tabledata "Purch. Cr. Memo Hdr." = R,
        tabledata "Sales Invoice Header" = R,
        tabledata "Sales Cr.Memo Header" = R,
        tabledata "G/L Entry" = RM;



    [EventSubscriber(ObjectType::Page, Page::"Payment Journal", OnBeforeActionEvent, "ExportPaymentsToFile", true, true)]
    local procedure PaymentJournalOnBeforeExportPaymentsToFile(var Rec: Record "Gen. Journal Line")
    begin
        SingleInstance.SetGenJnlBatchDetails(Rec);
        SingleInstance.SetFilterACHReport(true);
    end;

    [EventSubscriber(ObjectType::Page, Page::"Payment Journal", OnAfterActionEvent, "ExportPaymentsToFile", true, true)]
    local procedure PaymentJournalOnAfterExportPaymentsToFile(var Rec: Record "Gen. Journal Line")
    begin
        SingleInstance.ClearGenJnlBatchDetails();
        SingleInstance.SetFilterACHReport(false);
    end;





    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Purch.-Post", OnAfterUpdatePurchaseHeader, '', true, true)]
    local procedure PurchPostOnAfterUpdatePurchaseHeader(var VendorLedgerEntry: Record "Vendor Ledger Entry"; var PurchInvHeader: Record "Purch. Inv. Header"; var PurchCrMemoHdr: Record "Purch. Cr. Memo Hdr.")
    var
        RecRef: RecordRef;
        LoadNo: Code[20];
    begin
        RecRef.GetTable(VendorLedgerEntry);
        if not RecRef.FieldExist(PopulateEntryLoadNos.VendorLedgerEntryLoadNoFieldNo()) then
            exit;
        if PurchInvHeader."No." = '' then
            exit;
        LoadNo := LoadNoMgt.ResolvePurchInvoiceLoadNo(PurchInvHeader);
        if LoadNo <> '' then begin
            RecRef.Field(PopulateEntryLoadNos.VendorLedgerEntryLoadNoFieldNo()).Value(LoadNo);
            RecRef.Modify(false);
        end;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Purch.-Post", OnRunOnBeforeFinalizePosting, '', true, true)]
    local procedure PurchPostOnRunOnBeforeFinalizePosting(var PurchInvHeader: Record "Purch. Inv. Header"; var PurchCrMemoHdr: Record "Purch. Cr. Memo Hdr.")
    var
        VendorLedgerEntry: Record "Vendor Ledger Entry";
        LoadNo: Code[20];
        PreAssignedNo: Code[20];
    begin
        if not LoadNoFieldsExist(false) then
            exit;
        if PurchInvHeader."No." <> '' then
            if VendorLedgerEntry.Get(PurchInvHeader."Vendor Ledger Entry No.") then
                SetPostedVendorLedgerEntryLoadNo(VendorLedgerEntry, LoadNoMgt.ResolvePurchInvoiceLoadNo(PurchInvHeader), PurchInvHeader."Pre-Assigned No.");
        if PurchCrMemoHdr."No." <> '' then begin
            LoadNo := LoadNoMgt.ResolvePurchCrMemoLoadNo(PurchCrMemoHdr);
            PreAssignedNo := PurchCrMemoHdr."Pre-Assigned No.";
            LoadNoMgt.UpdatePostedPurchCrMemoLoadNo(PurchCrMemoHdr, LoadNo);
            if VendorLedgerEntry.Get(PurchCrMemoHdr."Vendor Ledger Entry No.") then
                SetPostedVendorLedgerEntryLoadNo(VendorLedgerEntry, LoadNo, PreAssignedNo);
        end;
    end;

    // The posted document's own entry and G/L rows take the resolved load. Payments applied
    // to it follow their own applications; other invoices and credit memos keep their own load.
    local procedure SetPostedVendorLedgerEntryLoadNo(var VendorLedgerEntry: Record "Vendor Ledger Entry"; LoadNo: Code[20]; PreAssignedNo: Code[20])
    var
        OldLoadNo: Code[20];
    begin
        OldLoadNo := PopulateEntryLoadNos.GetVendorLedgerEntryLoadNoValue(VendorLedgerEntry);
        if LoadNo = '' then begin
            if LoadNoMgt.IsStampedDocumentNo(OldLoadNo, VendorLedgerEntry."Document No.", PreAssignedNo) then begin
                PopulateEntryLoadNos.SetVendorLedgerEntryLoadNoValue(VendorLedgerEntry, '');
                VendorLedgerEntry.Modify(false);
            end;
            ClearDocumentNoOnGLEntries(VendorLedgerEntry."Document No.", VendorLedgerEntry."Transaction No.", PreAssignedNo);
            UpdateLoadNosForAppliedVendorEntries(VendorLedgerEntry."Entry No.");
            exit;
        end;
        if OldLoadNo <> LoadNo then begin
            PopulateEntryLoadNos.SetVendorLedgerEntryLoadNoValue(VendorLedgerEntry, LoadNo);
            VendorLedgerEntry.Modify(false);
        end;
        ReplaceDocumentGLEntryLoadNo(VendorLedgerEntry."Document No.", VendorLedgerEntry."Transaction No.", LoadNo, OldLoadNo, PreAssignedNo);
        VendorLedgerEntry.CalcFields(Amount);
        CopyLoadNoToGLEntry(false, LoadNo, VendorLedgerEntry.Amount, VendorLedgerEntry."Vendor No.", VendorLedgerEntry."Document No.", VendorLedgerEntry."Transaction No.", VendorLedgerEntry."Posting Date", VendorLedgerEntry."Entry No.");

        UpdateLoadNosForAppliedVendorEntries(VendorLedgerEntry."Entry No.");
    end;















    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Sales-Post", OnAfterUpdateSalesHeader, '', true, true)]
    local procedure SalesPostOnAfterUpdateSalesHeader(var CustLedgerEntry: Record "Cust. Ledger Entry"; var SalesInvoiceHeader: Record "Sales Invoice Header"; var SalesCrMemoHeader: Record "Sales Cr.Memo Header")
    var
        RecRef: RecordRef;
        LoadNo: Code[20];
    begin
        RecRef.GetTable(CustLedgerEntry);
        if not RecRef.FieldExist(PopulateEntryLoadNos.CustomerLedgerEntryLoadNoFieldNo()) then
            exit;
        if SalesInvoiceHeader."No." = '' then
            exit;
        LoadNo := LoadNoMgt.ResolveSalesInvoiceLoadNo(SalesInvoiceHeader);
        if LoadNo <> '' then begin
            RecRef.Field(PopulateEntryLoadNos.CustomerLedgerEntryLoadNoFieldNo()).Value(LoadNo);
            RecRef.Modify(false);
        end;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Sales-Post", OnRunOnBeforeFinalizePosting, '', true, true)]
    local procedure SalesPostOnRunOnBeforeFinalizePosting(var SalesInvoiceHeader: Record "Sales Invoice Header"; var SalesCrMemoHeader: Record "Sales Cr.Memo Header")
    var
        CustLedgerEntry: Record "Cust. Ledger Entry";
        LoadNo: Code[20];
        PreAssignedNo: Code[20];
    begin
        if not LoadNoFieldsExist(true) then
            exit;
        if SalesInvoiceHeader."No." <> '' then
            if CustLedgerEntry.Get(SalesInvoiceHeader."Cust. Ledger Entry No.") then
                SetPostedCustLedgerEntryLoadNo(CustLedgerEntry, LoadNoMgt.ResolveSalesInvoiceLoadNo(SalesInvoiceHeader), SalesInvoiceHeader."Pre-Assigned No.");
        if SalesCrMemoHeader."No." <> '' then begin
            LoadNo := LoadNoMgt.ResolveSalesCrMemoLoadNo(SalesCrMemoHeader);
            PreAssignedNo := SalesCrMemoHeader."Pre-Assigned No.";
            LoadNoMgt.UpdatePostedSalesCrMemoLoadNo(SalesCrMemoHeader, LoadNo);
            if CustLedgerEntry.Get(SalesCrMemoHeader."Cust. Ledger Entry No.") then
                SetPostedCustLedgerEntryLoadNo(CustLedgerEntry, LoadNo, PreAssignedNo);
        end;
    end;

    // Same rule as SetPostedVendorLedgerEntryLoadNo.
    local procedure SetPostedCustLedgerEntryLoadNo(var CustLedgerEntry: Record "Cust. Ledger Entry"; LoadNo: Code[20]; PreAssignedNo: Code[20])
    var
        OldLoadNo: Code[20];
    begin
        OldLoadNo := PopulateEntryLoadNos.GetCustLedgerEntryLoadNoValue(CustLedgerEntry);
        if LoadNo = '' then begin
            if LoadNoMgt.IsStampedDocumentNo(OldLoadNo, CustLedgerEntry."Document No.", PreAssignedNo) then begin
                PopulateEntryLoadNos.SetCustLedgerEntryLoadNoValue(CustLedgerEntry, '');
                CustLedgerEntry.Modify(false);
            end;
            ClearDocumentNoOnGLEntries(CustLedgerEntry."Document No.", CustLedgerEntry."Transaction No.", PreAssignedNo);
            UpdateLoadNosForAppliedCustomerEntries(CustLedgerEntry."Entry No.");
            exit;
        end;
        if OldLoadNo <> LoadNo then begin
            PopulateEntryLoadNos.SetCustLedgerEntryLoadNoValue(CustLedgerEntry, LoadNo);
            CustLedgerEntry.Modify(false);
        end;
        ReplaceDocumentGLEntryLoadNo(CustLedgerEntry."Document No.", CustLedgerEntry."Transaction No.", LoadNo, OldLoadNo, PreAssignedNo);
        CustLedgerEntry.CalcFields(Amount);
        CopyLoadNoToGLEntry(true, LoadNo, CustLedgerEntry.Amount, CustLedgerEntry."Customer No.", CustLedgerEntry."Document No.", CustLedgerEntry."Transaction No.", CustLedgerEntry."Posting Date", CustLedgerEntry."Entry No.");

        UpdateLoadNosForAppliedCustomerEntries(CustLedgerEntry."Entry No.");
    end;

    local procedure ClearDocumentNoOnGLEntries(DocumentNo: Code[20]; TransactionNo: Integer; PreAssignedNo: Code[20])
    var
        GLEntry: Record "G/L Entry";
    begin
        GLEntry.SetCurrentKey("Transaction No.");
        GLEntry.SetRange("Transaction No.", TransactionNo);
        GLEntry.SetRange("Document No.", DocumentNo);
        if GLEntry.FindSet(true) then
            repeat
                if LoadNoMgt.IsStampedDocumentNo(PopulateEntryLoadNos.GetGeneralLedgerEntryLoadNoValue(GLEntry), DocumentNo, PreAssignedNo) then begin
                    PopulateEntryLoadNos.SetGeneralLedgerEntryLoadNoValue(GLEntry, '');
                    GLEntry.Modify(false);
                end;
            until GLEntry.Next() = 0;
    end;

    // Nalashaa stamps the document's G/L rows with the raw Pre-Assigned No. while posting; replace only that
    // (or a blank or the entry's previous value) on this document's own transaction.
    local procedure ReplaceDocumentGLEntryLoadNo(DocumentNo: Code[20]; TransactionNo: Integer; LoadNo: Code[20]; OldLoadNo: Code[20]; PreAssignedNo: Code[20])
    var
        GLEntry: Record "G/L Entry";
        RecRef: RecordRef;
    begin
        GLEntry.SetCurrentKey("Transaction No.");
        GLEntry.SetRange("Transaction No.", TransactionNo);
        GLEntry.SetRange("Document No.", DocumentNo);
        RecRef.GetTable(GLEntry);
        RecRef.Field(PopulateEntryLoadNos.GeneralLedgerEntryLoadNoFieldNo()).SetFilter('%1|%2|%3', '', OldLoadNo, PreAssignedNo);
        if RecRef.FindSet(true) then
            repeat
                if Format(RecRef.Field(PopulateEntryLoadNos.GeneralLedgerEntryLoadNoFieldNo()).Value()) <> LoadNo then begin
                    RecRef.Field(PopulateEntryLoadNos.GeneralLedgerEntryLoadNoFieldNo()).Value(LoadNo);
                    RecRef.Modify(false);
                end;
            until RecRef.Next() = 0;
        RecRef.Close();
    end;









    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Gen. Jnl.-Post Batch", OnBeforeCode, '', true, true)]
    local procedure GenJnlPostBatchOnBeforeCode()
    begin
        ClearSavedValues();
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Gen. Jnl.-Post Line", OnAfterInitNextEntryNo, '', true, true)]
    local procedure GenJnlPostLineOnAfterInitNextEntryNo(var NextTransactionNo: Integer)
    var
        GLEntry: Record "G/L Entry";
    begin
        // BC continues from the Transaction No. of the last G/L entry by Entry No., so a G/L entry
        // inserted at the end with an older Transaction No. rewinds the counter and later postings
        // reuse numbers that already belong to other transactions.
        GLEntry.SetCurrentKey("Transaction No.");
        GLEntry.SetLoadFields("Transaction No.");
        if GLEntry.FindLast() then
            if GLEntry."Transaction No." >= NextTransactionNo then
                NextTransactionNo := GLEntry."Transaction No." + 1;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Gen. Jnl.-Post Line", OnAfterPostApply, '', true, true)]
    local procedure GenJnlPostLineOnAfterPostApply(GenJnlLine: Record "Gen. Journal Line"; var DtldCVLedgEntryBuf: Record "Detailed CV Ledg. Entry Buffer"; var OldCVLedgEntryBuf: Record "CV Ledger Entry Buffer"; var NewCVLedgEntryBuf: Record "CV Ledger Entry Buffer"; var NewCVLedgEntryBuf2: Record "CV Ledger Entry Buffer")
    begin
        case GenJnlLine."Account Type" of
            GenJnlLine."Account Type"::Vendor:
                begin
                    SingleInstance.AddVendorLedgerEntryNo(OldCVLedgEntryBuf."Entry No.");
                    SingleInstance.AddVendorLedgerEntryNo(NewCVLedgEntryBuf."Entry No.");
                    SingleInstance.AddVendorLedgerEntryNo(NewCVLedgEntryBuf2."Entry No.");
                end;
            GenJnlLine."Account Type"::Customer:
                begin
                    SingleInstance.AddCustomerLedgerEntryNo(OldCVLedgEntryBuf."Entry No.");
                    SingleInstance.AddCustomerLedgerEntryNo(NewCVLedgEntryBuf."Entry No.");
                    SingleInstance.AddCustomerLedgerEntryNo(NewCVLedgEntryBuf2."Entry No.");
                end;
        end;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Gen. Jnl.-Post Line", OnBeforeApplyVendLedgEntry, '', true, true)]
    local procedure GenJnlPostLineOnBeforeApplyVendLedgEntry()
    begin
        SingleInstance.ClearAppliedLoadNos();
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Gen. Jnl.-Post Line", OnBeforeApplyCustLedgEntry, '', true, true)]
    local procedure GenJnlPostLineOnBeforeApplyCustLedgEntry()
    begin
        SingleInstance.ClearAppliedLoadNos();
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Gen. Jnl.-Post Line", OnBeforeVendLedgEntryInsert, '', true, true)]
    local procedure GenJnlPostLineOnBeforeVendLedgEntryInsert(var VendorLedgerEntry: Record "Vendor Ledger Entry")
    var
        LoadNos: List of [Code[20]];
        LoadNo: Code[20];
        SeveralLoads: Boolean;
    begin
        SingleInstance.GetAppliedLoadNos(LoadNos, SeveralLoads);
        SingleInstance.ClearAppliedLoadNos();
        if (LoadNos.Count() = 0) and not SeveralLoads then
            exit;
        if AppliedLoadNos.IsPostedVendorDocument(VendorLedgerEntry) then
            exit;
        LoadNo := AppliedLoadNos.SingleLoadNo(LoadNos, SeveralLoads);
        PopulateEntryLoadNos.SetVendorLedgerEntryLoadNoValue(VendorLedgerEntry, LoadNo);
        if LoadNo = '' then
            SingleInstance.SetSeveralLoadsEntry(VendorLedgerEntry."Entry No.", LoadNos);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Gen. Jnl.-Post Line", OnBeforeCustLedgEntryInsert, '', true, true)]
    local procedure GenJnlPostLineOnBeforeCustLedgEntryInsert(var CustLedgerEntry: Record "Cust. Ledger Entry")
    var
        LoadNos: List of [Code[20]];
        LoadNo: Code[20];
        SeveralLoads: Boolean;
    begin
        SingleInstance.GetAppliedLoadNos(LoadNos, SeveralLoads);
        SingleInstance.ClearAppliedLoadNos();
        if (LoadNos.Count() = 0) and not SeveralLoads then
            exit;
        if AppliedLoadNos.IsPostedCustDocument(CustLedgerEntry) then
            exit;
        LoadNo := AppliedLoadNos.SingleLoadNo(LoadNos, SeveralLoads);
        PopulateEntryLoadNos.SetCustLedgerEntryLoadNoValue(CustLedgerEntry, LoadNo);
        if LoadNo = '' then
            SingleInstance.SetSeveralLoadsEntry(CustLedgerEntry."Entry No.", LoadNos);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Gen. Jnl.-Post Line", OnApplyVendLedgEntryOnBeforeTempOldVendLedgEntryDelete, '', true, true)]
    local procedure GenJnlPostLineOnApplyVendLedgEntryOnBeforeTempOldVendLedgEntryDelete(var GenJournalLine: Record "Gen. Journal Line"; var TempVendorLedgerEntry: Record "Vendor Ledger Entry" temporary; var NewCVLedgEntryBuf: Record "CV Ledger Entry Buffer"; var OldCVLedgEntryBuf: Record "CV Ledger Entry Buffer")
    var
        LoadNos: List of [Code[20]];
        SeveralLoads: Boolean;
    begin
        SingleInstance.AddAppliesToDocNo(GenJournalLine."Line No.", GenJournalLine."Applies-to Doc. No.");
        if SingleInstance.GetAppliesToDocNos().Get(GenJournalLine."Line No.").Count() = 2 then
            SingleInstance.AddMultiLoadVendorLedgerEntryNo(NewCVLedgEntryBuf."Entry No.");
        SingleInstance.GetAppliedLoadNos(LoadNos, SeveralLoads);
        AppliedLoadNos.AddVendorEntryLoadNo(TempVendorLedgerEntry, LoadNos, SeveralLoads);
        SingleInstance.SetAppliedLoadNos(LoadNos, SeveralLoads);
        AppliedLoadNos.ClearBufferLoadNo(NewCVLedgEntryBuf);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Gen. Jnl.-Post Line", OnApplyCustLedgEntryOnBeforeTempOldCustLedgEntryDelete, '', true, true)]
    local procedure GenJnlPostLineOnApplyCustLedgEntryOnBeforeTempOldCustLedgEntryDelete(var TempOldCustLedgEntry: Record "Cust. Ledger Entry" temporary; var NewCVLedgEntryBuf: Record "CV Ledger Entry Buffer"; var GenJnlLine: Record "Gen. Journal Line"; var OldCVLedgEntryBuf: Record "CV Ledger Entry Buffer")
    var
        LoadNos: List of [Code[20]];
        SeveralLoads: Boolean;
    begin
        SingleInstance.AddAppliesToDocNo(GenJnlLine."Line No.", GenJnlLine."Applies-to Doc. No.");
        if SingleInstance.GetAppliesToDocNos().Get(GenJnlLine."Line No.").Count() = 2 then
            SingleInstance.AddMultiLoadCustomerLedgerEntryNo(NewCVLedgEntryBuf."Entry No.");
        SingleInstance.GetAppliedLoadNos(LoadNos, SeveralLoads);
        AppliedLoadNos.AddCustEntryLoadNo(TempOldCustLedgEntry, LoadNos, SeveralLoads);
        SingleInstance.SetAppliedLoadNos(LoadNos, SeveralLoads);
        AppliedLoadNos.ClearBufferLoadNo(NewCVLedgEntryBuf);
    end;





    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Gen. Jnl.-Post Batch", OnProcessLinesOnAfterPostGenJnlLines, '', true, true)]
    local procedure GenJnlPostBatchOnProcessLinesOnAfterPostGenJnlLines()
    var
        VendorLedgerEntry: Record "Vendor Ledger Entry";
        CustLedgerEntry: Record "Cust. Ledger Entry";
        RecRef: RecordRef;
        AppliesToDocNos: Dictionary of [Integer, List of [Code[20]]];
        DocNos, SeveralLoadNos : List of [Code[20]];
        LoadNo, AppliedToDocNo : Code[20];
        EntryNos: List of [Integer];
        EntryNo, LineNo : Integer;
    begin
        RecRef.Open(Database::"Vendor Ledger Entry");
        if RecRef.FieldExist(PopulateEntryLoadNos.VendorLedgerEntryLoadNoFieldNo()) then begin
            EntryNos := SingleInstance.GetVendorLedgerEntryNo();
            foreach EntryNo in EntryNos do begin
                VendorLedgerEntry.Get(EntryNo);
                VendorLedgerEntry.CalcFields(Amount);
                RecRef.GetTable(VendorLedgerEntry);
                LoadNo := Format(RecRef.Field(PopulateEntryLoadNos.VendorLedgerEntryLoadNoFieldNo()).Value());
                if (LoadNo <> '') and not LoadNoMgt.IsStampedDocumentNo(LoadNo, VendorLedgerEntry."Document No.", '') then
                    CopyLoadNoToGLEntry(false, LoadNo, VendorLedgerEntry.Amount, VendorLedgerEntry."Vendor No.", VendorLedgerEntry."Document No.", VendorLedgerEntry."Transaction No.", VendorLedgerEntry."Posting Date", VendorLedgerEntry."Entry No.");
                if SingleInstance.GetSeveralLoadsEntry(EntryNo, SeveralLoadNos) then
                    SetEntryGLLoadNos(false, EntryNo, VendorLedgerEntry.Amount, VendorLedgerEntry."Vendor No.", VendorLedgerEntry."Document No.", VendorLedgerEntry."Transaction No.", '', '', LoadNoMgt.JoinLoadNos(SeveralLoadNos), false);
            end;

            EntryNos := SingleInstance.GetMultiLoadVendorLedgerEntryNo();
            foreach EntryNo in EntryNos do begin
                VendorLedgerEntry.Get(EntryNo);
                SetMultiLoadNos(false, VendorLedgerEntry."Vendor No.", VendorLedgerEntry."Transaction No.");
            end;
            Clear(EntryNos);
        end;
        RecRef.Close();

        RecRef.Open(Database::"Cust. Ledger Entry");
        if RecRef.FieldExist(PopulateEntryLoadNos.CustomerLedgerEntryLoadNoFieldNo()) then begin
            EntryNos := SingleInstance.GetCustomerLedgerEntryNo();
            foreach EntryNo in EntryNos do begin
                CustLedgerEntry.Get(EntryNo);
                CustLedgerEntry.CalcFields(Amount);
                RecRef.GetTable(CustLedgerEntry);
                LoadNo := Format(RecRef.Field(PopulateEntryLoadNos.CustomerLedgerEntryLoadNoFieldNo()).Value());
                if (LoadNo <> '') and not LoadNoMgt.IsStampedDocumentNo(LoadNo, CustLedgerEntry."Document No.", '') then
                    CopyLoadNoToGLEntry(true, LoadNo, CustLedgerEntry.Amount, CustLedgerEntry."Customer No.", CustLedgerEntry."Document No.", CustLedgerEntry."Transaction No.", CustLedgerEntry."Posting Date", CustLedgerEntry."Entry No.");
                if SingleInstance.GetSeveralLoadsEntry(EntryNo, SeveralLoadNos) then
                    SetEntryGLLoadNos(true, EntryNo, CustLedgerEntry.Amount, CustLedgerEntry."Customer No.", CustLedgerEntry."Document No.", CustLedgerEntry."Transaction No.", '', '', LoadNoMgt.JoinLoadNos(SeveralLoadNos), false);
            end;

            EntryNos := SingleInstance.GetMultiLoadCustomerLedgerEntryNo();
            foreach EntryNo in EntryNos do begin
                CustLedgerEntry.Get(EntryNo);
                SetMultiLoadNos(true, CustLedgerEntry."Customer No.", CustLedgerEntry."Transaction No.");
            end;
        end;

        ClearSavedValues();
    end;





    local procedure SetMultiLoadNos(IsCustomer: Boolean; SourceNo: Code[20]; TransactionNo: Integer)
    var
        GLEntry, GLEntry2 : Record "G/L Entry";
        RecRef: RecordRef;
        LoadNos: List of [Code[20]];
        LoadNo: Code[20];
        HasEntryWithoutLoad: Boolean;
    begin
        RecRef.GetTable(GLEntry);
        RecRef.Field(PopulateEntryLoadNos.GeneralLedgerEntryLoadNoFieldNo()).SetRange('');
        RecRef.SetTable(GLEntry);
        GLEntry.SetRange("Transaction No.", TransactionNo);
        if IsCustomer then
            GLEntry.SetRange("Bal. Account Type", GLEntry."Bal. Account Type"::Customer)
        else
            GLEntry.SetRange("Bal. Account Type", GLEntry."Bal. Account Type"::Vendor);
        GLEntry.SetRange("Bal. Account No.", SourceNo);
        GLEntry.SetRange("BA Multi-Load No.", '');
        if not GLEntry.FindFirst() then
            exit;

        RecRef.GetTable(GLEntry2);
        RecRef.Field(PopulateEntryLoadNos.GeneralLedgerEntryLoadNoFieldNo()).SetFilter('<>%1', '');
        RecRef.SetTable(GLEntry2);
        GLEntry2.SetFilter("Entry No.", '<>%1', GLEntry."Entry No.");
        GLEntry2.SetRange("Transaction No.", TransactionNo);
        if IsCustomer then
            GLEntry2.SetRange("Source Type", GLEntry."Source Type"::Customer)
        else
            GLEntry2.SetRange("Source Type", GLEntry."Source Type"::Vendor);
        GLEntry2.SetRange("Source No.", SourceNo);
        if GLEntry2.FindSet() then
            repeat
                LoadNo := PopulateEntryLoadNos.GetGeneralLedgerEntryLoadNoValue(GLEntry2);
                if not LoadNoMgt.IsStampedDocumentNo(LoadNo, GLEntry2."Document No.", '') and not LoadNos.Contains(LoadNo) then
                    LoadNos.Add(LoadNo);
            until GLEntry2.Next() = 0;
        HasEntryWithoutLoad := AddLoadNosOfEntriesWithoutLoad(IsCustomer, SourceNo, TransactionNo, LoadNos);
        if LoadNos.Count() = 0 then
            exit;

        if (LoadNos.Count() = 1) and not HasEntryWithoutLoad then begin
            RecRef.GetTable(GLEntry);
            RecRef.Field(PopulateEntryLoadNos.GeneralLedgerEntryLoadNoFieldNo()).Value(LoadNos.Get(1));
            RecRef.Modify(false);
            exit;
        end;

        GLEntry."BA Multi-Load No." := CopyStr(LoadNoMgt.JoinLoadNos(LoadNos), 1, MaxStrLen(GLEntry."BA Multi-Load No."));
        GLEntry.Modify(false);
    end;

    // The bank row covers every payment in the transaction, so one that has no single load keeps the row from getting one.
    local procedure AddLoadNosOfEntriesWithoutLoad(IsCustomer: Boolean; SourceNo: Code[20]; TransactionNo: Integer; var LoadNos: List of [Code[20]]) Found: Boolean
    var
        VendorLedgerEntry: Record "Vendor Ledger Entry";
        CustLedgerEntry: Record "Cust. Ledger Entry";
    begin
        if IsCustomer then begin
            CustLedgerEntry.SetCurrentKey("Transaction No.");
            CustLedgerEntry.SetRange("Transaction No.", TransactionNo);
            CustLedgerEntry.SetRange("Customer No.", SourceNo);
            if CustLedgerEntry.FindSet() then
                repeat
                    if PopulateEntryLoadNos.GetCustLedgerEntryLoadNoValue(CustLedgerEntry) = '' then begin
                        Found := true;
                        AddSeveralLoadNos(CustLedgerEntry."Entry No.", LoadNos);
                    end;
                until CustLedgerEntry.Next() = 0;
            exit;
        end;
        VendorLedgerEntry.SetCurrentKey("Transaction No.");
        VendorLedgerEntry.SetRange("Transaction No.", TransactionNo);
        VendorLedgerEntry.SetRange("Vendor No.", SourceNo);
        if VendorLedgerEntry.FindSet() then
            repeat
                if PopulateEntryLoadNos.GetVendorLedgerEntryLoadNoValue(VendorLedgerEntry) = '' then begin
                    Found := true;
                    AddSeveralLoadNos(VendorLedgerEntry."Entry No.", LoadNos);
                end;
            until VendorLedgerEntry.Next() = 0;
    end;

    local procedure AddSeveralLoadNos(EntryNo: Integer; var LoadNos: List of [Code[20]])
    var
        EntryLoadNos: List of [Code[20]];
        LoadNo: Code[20];
    begin
        if not SingleInstance.GetSeveralLoadsEntry(EntryNo, EntryLoadNos) then
            exit;
        foreach LoadNo in EntryLoadNos do
            if not LoadNos.Contains(LoadNo) then
                LoadNos.Add(LoadNo);
    end;








    // Two payments of the same amount to one vendor can share a transaction: each fills only its own G/L rows.
    local procedure CopyLoadNoToGLEntry(IsCustomer: Boolean; LoadNo: Code[20]; Amount: Decimal; SourceNo: Code[20]; DocumentNo: Code[20]; TransactionNo: Integer; PostingDate: Date; LedgerEntryNo: Integer)
    var
        GLEntry: Record "G/L Entry";
        RecRef: RecordRef;
    begin
        RecRef.Open(Database::"G/L Entry");
        RecRef.Field(PopulateEntryLoadNos.GeneralLedgerEntryLoadNoFieldNo()).SetRange('');
        RecRef.SetTable(GLEntry);
        RecRef.Close();

        GLEntry.SetCurrentKey("Transaction No.");
        GLEntry.SetRange("Transaction No.", TransactionNo);
        GLEntry.SetRange("Posting Date", PostingDate);
        GLEntry.SetFilter(Amount, '%1|%2', Amount, -Amount);
        SetSourceFilter(GLEntry, IsCustomer, SourceNo);
        if GLEntry.FindSet(true) then
            repeat
                if not IsOtherLedgerEntry(IsCustomer, GLEntry."Entry No.", LedgerEntryNo) then begin
                    PopulateEntryLoadNos.SetGeneralLedgerEntryLoadNoValue(GLEntry, LoadNo);
                    GLEntry.Modify(false);
                end;
            until GLEntry.Next() = 0;

        SetBalancingFilter(GLEntry, IsCustomer, SourceNo);
        if DocumentHasOtherLedgerEntry(IsCustomer, LedgerEntryNo, SourceNo, DocumentNo, TransactionNo) then
            GLEntry.SetRange("Entry No.", FindOwnBalancingEntryNo(IsCustomer, LedgerEntryNo, SourceNo, DocumentNo, TransactionNo));
        if GLEntry.FindSet(true) then
            repeat
                PopulateEntryLoadNos.SetGeneralLedgerEntryLoadNoValue(GLEntry, LoadNo);
                GLEntry.Modify(false);
            until GLEntry.Next() = 0;
    end;

    // Writes the Load No. (over a blank or OldLoadNo) and the Multi-Load No. list on a payment's G/L rows: every row of
    // the document when it holds one payment, else only the payment's own rows.
    local procedure SetEntryGLLoadNos(IsCustomer: Boolean; LedgerEntryNo: Integer; Amount: Decimal; SourceNo: Code[20]; DocumentNo: Code[20]; TransactionNo: Integer; OldLoadNo: Code[20]; LoadNo: Code[20]; MultiLoadNo: Text; KeepMultiLoadNo: Boolean)
    var
        GLEntry: Record "G/L Entry";
        SharedDocument: Boolean;
    begin
        SharedDocument := DocumentHasOtherLedgerEntry(IsCustomer, LedgerEntryNo, SourceNo, DocumentNo, TransactionNo);
        GLEntry.SetCurrentKey("Transaction No.");
        GLEntry.SetRange("Transaction No.", TransactionNo);
        GLEntry.SetRange("Document No.", DocumentNo);
        SetSourceFilter(GLEntry, IsCustomer, SourceNo);
        if SharedDocument then
            GLEntry.SetRange("Entry No.", LedgerEntryNo);
        WriteLoadNosToGLEntries(GLEntry, OldLoadNo, LoadNo, MultiLoadNo, KeepMultiLoadNo);

        GLEntry.SetRange("Entry No.");
        SetBalancingFilter(GLEntry, IsCustomer, SourceNo);
        if SharedDocument then begin
            GLEntry.SetFilter(Amount, '%1|%2', Amount, -Amount);
            GLEntry.SetRange("Entry No.", FindOwnBalancingEntryNo(IsCustomer, LedgerEntryNo, SourceNo, DocumentNo, TransactionNo));
        end;
        WriteLoadNosToGLEntries(GLEntry, OldLoadNo, LoadNo, MultiLoadNo, KeepMultiLoadNo);
    end;

    local procedure WriteLoadNosToGLEntries(var GLEntry: Record "G/L Entry"; OldLoadNo: Code[20]; LoadNo: Code[20]; MultiLoadNo: Text; KeepMultiLoadNo: Boolean)
    var
        GLEntry2: Record "G/L Entry";
        CurrentLoadNo: Code[20];
    begin
        if not GLEntry.FindSet(true) then
            exit;
        repeat
            GLEntry2 := GLEntry;
            CurrentLoadNo := PopulateEntryLoadNos.GetGeneralLedgerEntryLoadNoValue(GLEntry2);
            if CurrentLoadNo in ['', OldLoadNo] then
                PopulateEntryLoadNos.SetGeneralLedgerEntryLoadNoValue(GLEntry2, LoadNo);
            if not KeepMultiLoadNo then
                GLEntry2."BA Multi-Load No." := CopyStr(MultiLoadNo, 1, MaxStrLen(GLEntry2."BA Multi-Load No."));
            if (GLEntry2."BA Multi-Load No." <> GLEntry."BA Multi-Load No.") or (PopulateEntryLoadNos.GetGeneralLedgerEntryLoadNoValue(GLEntry2) <> CurrentLoadNo) then
                GLEntry2.Modify(false);
        until GLEntry.Next() = 0;
    end;

    local procedure SetSourceFilter(var GLEntry: Record "G/L Entry"; IsCustomer: Boolean; SourceNo: Code[20])
    begin
        if IsCustomer then
            GLEntry.SetRange("Source Type", GLEntry."Source Type"::Customer)
        else
            GLEntry.SetRange("Source Type", GLEntry."Source Type"::Vendor);
        GLEntry.SetRange("Source No.", SourceNo);
    end;

    local procedure SetBalancingFilter(var GLEntry: Record "G/L Entry"; IsCustomer: Boolean; SourceNo: Code[20])
    begin
        GLEntry.SetRange("Source Type");
        GLEntry.SetRange("Source No.");
        if IsCustomer then
            GLEntry.SetRange("Bal. Account Type", GLEntry."Bal. Account Type"::Customer)
        else
            GLEntry.SetRange("Bal. Account Type", GLEntry."Bal. Account Type"::Vendor);
        GLEntry.SetRange("Bal. Account No.", SourceNo);
    end;

    // A receivables or payables G/L entry has the Entry No. of its customer or vendor ledger entry.
    local procedure IsOtherLedgerEntry(IsCustomer: Boolean; GLEntryNo: Integer; LedgerEntryNo: Integer): Boolean
    var
        VendorLedgerEntry: Record "Vendor Ledger Entry";
        CustLedgerEntry: Record "Cust. Ledger Entry";
    begin
        if GLEntryNo = LedgerEntryNo then
            exit(false);
        if IsCustomer then
            exit(CustLedgerEntry.Get(GLEntryNo));
        exit(VendorLedgerEntry.Get(GLEntryNo));
    end;

    // A document with several payments has its receivables or payables rows first and then, in the same order, one bank row
    // for each payment, or one bank row for all of them. Returns 0 when the payment has no bank row of its own.
    local procedure FindOwnBalancingEntryNo(IsCustomer: Boolean; LedgerEntryNo: Integer; SourceNo: Code[20]; DocumentNo: Code[20]; TransactionNo: Integer): Integer
    var
        GLEntry: Record "G/L Entry";
        VendorLedgerEntry: Record "Vendor Ledger Entry";
        CustLedgerEntry: Record "Cust. Ledger Entry";
        EntryCount, EarlierEntryCount : Integer;
    begin
        if IsCustomer then begin
            CustLedgerEntry.SetCurrentKey("Transaction No.");
            CustLedgerEntry.SetRange("Transaction No.", TransactionNo);
            CustLedgerEntry.SetRange("Document No.", DocumentNo);
            CustLedgerEntry.SetRange("Customer No.", SourceNo);
            EntryCount := CustLedgerEntry.Count();
            CustLedgerEntry.SetFilter("Entry No.", '<%1', LedgerEntryNo);
            EarlierEntryCount := CustLedgerEntry.Count();
        end else begin
            VendorLedgerEntry.SetCurrentKey("Transaction No.");
            VendorLedgerEntry.SetRange("Transaction No.", TransactionNo);
            VendorLedgerEntry.SetRange("Document No.", DocumentNo);
            VendorLedgerEntry.SetRange("Vendor No.", SourceNo);
            EntryCount := VendorLedgerEntry.Count();
            VendorLedgerEntry.SetFilter("Entry No.", '<%1', LedgerEntryNo);
            EarlierEntryCount := VendorLedgerEntry.Count();
        end;

        GLEntry.SetCurrentKey("Transaction No.");
        GLEntry.SetLoadFields("Entry No.");
        GLEntry.SetRange("Transaction No.", TransactionNo);
        GLEntry.SetRange("Document No.", DocumentNo);
        SetBalancingFilter(GLEntry, IsCustomer, SourceNo);
        if GLEntry.Count() <> EntryCount then
            exit(0);
        GLEntry.FindSet();
        if EarlierEntryCount > 0 then
            GLEntry.Next(EarlierEntryCount);
        exit(GLEntry."Entry No.");
    end;

    local procedure DocumentHasOtherLedgerEntry(IsCustomer: Boolean; LedgerEntryNo: Integer; SourceNo: Code[20]; DocumentNo: Code[20]; TransactionNo: Integer): Boolean
    var
        VendorLedgerEntry: Record "Vendor Ledger Entry";
        CustLedgerEntry: Record "Cust. Ledger Entry";
    begin
        if IsCustomer then begin
            CustLedgerEntry.SetCurrentKey("Transaction No.");
            CustLedgerEntry.SetRange("Transaction No.", TransactionNo);
            CustLedgerEntry.SetRange("Document No.", DocumentNo);
            CustLedgerEntry.SetRange("Customer No.", SourceNo);
            CustLedgerEntry.SetFilter("Entry No.", '<>%1', LedgerEntryNo);
            exit(not CustLedgerEntry.IsEmpty());
        end;
        VendorLedgerEntry.SetCurrentKey("Transaction No.");
        VendorLedgerEntry.SetRange("Transaction No.", TransactionNo);
        VendorLedgerEntry.SetRange("Document No.", DocumentNo);
        VendorLedgerEntry.SetRange("Vendor No.", SourceNo);
        VendorLedgerEntry.SetFilter("Entry No.", '<>%1', LedgerEntryNo);
        exit(not VendorLedgerEntry.IsEmpty());
    end;


    local procedure ClearSavedValues()
    begin
        SingleInstance.ClearVendorLedgerEntryNos();
        SingleInstance.ClearCustomerLedgerEntryNos();
        SingleInstance.ClearMultiLoadVendorLedgerEntryNos();
        SingleInstance.ClearMultiLoadCustomerLedgerEntryNos();
        SingleInstance.ClearAppliesToDocNos();
        SingleInstance.ClearAppliedLoadNos();
        SingleInstance.ClearSeveralLoadsEntries();
    end;







    [EventSubscriber(ObjectType::Codeunit, Codeunit::"VendEntry-Apply Posted Entries", OnAfterPostUnapplyVendLedgEntry, '', true, true)]
    local procedure VendEntryApplyPostedEntriesOnAfterPostUnapplyVendLedgEntry(var TempVendorLedgerEntry: Record "Vendor Ledger Entry" temporary)
    var
        VendorLedgerEntry: Record "Vendor Ledger Entry";
        OldLoadNo: Code[20];
    begin
        if TempVendorLedgerEntry.FindSet() then
            repeat
                if VendorLedgerEntry.Get(TempVendorLedgerEntry."Entry No.") and not (VendorLedgerEntry."Document Type" in [VendorLedgerEntry."Document Type"::Invoice, VendorLedgerEntry."Document Type"::"Credit Memo"]) then begin
                    OldLoadNo := PopulateEntryLoadNos.GetVendorLedgerEntryLoadNoValue(VendorLedgerEntry);
                    PopulateEntryLoadNos.SetVendorLedgerEntryLoadNoValue(VendorLedgerEntry, '');
                    VendorLedgerEntry.Modify(false);
                    VendorLedgerEntry.CalcFields(Amount);
                    SetEntryGLLoadNos(false, VendorLedgerEntry."Entry No.", VendorLedgerEntry.Amount, VendorLedgerEntry."Vendor No.", VendorLedgerEntry."Document No.", VendorLedgerEntry."Transaction No.", OldLoadNo, '', '', true);
                    UpdateVendorEntryFromApplications(VendorLedgerEntry."Entry No.");
                end;
            until TempVendorLedgerEntry.Next() = 0;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"CustEntry-Apply Posted Entries", OnAfterPostUnapplyCustLedgEntry, '', true, true)]
    local procedure CustEntryApplyPostedEntriesOnAfterPostUnapplyCustLedgEntry(var TempCustLedgerEntry: Record "Cust. Ledger Entry" temporary)
    var
        CustLedgerEntry: Record "Cust. Ledger Entry";
        OldLoadNo: Code[20];
    begin
        TempCustLedgerEntry.SetFilter("Document Type", '<>%1&<>%2', CustLedgerEntry."Document Type"::Invoice, CustLedgerEntry."Document Type"::"Credit Memo");
        if TempCustLedgerEntry.FindSet() then
            repeat
                if CustLedgerEntry.Get(TempCustLedgerEntry."Entry No.") and not (CustLedgerEntry."Document Type" in [CustLedgerEntry."Document Type"::Invoice, CustLedgerEntry."Document Type"::"Credit Memo"]) then begin
                    OldLoadNo := PopulateEntryLoadNos.GetCustLedgerEntryLoadNoValue(CustLedgerEntry);
                    PopulateEntryLoadNos.SetCustLedgerEntryLoadNoValue(CustLedgerEntry, '');
                    CustLedgerEntry.Modify(false);
                    CustLedgerEntry.CalcFields(Amount);
                    SetEntryGLLoadNos(true, CustLedgerEntry."Entry No.", CustLedgerEntry.Amount, CustLedgerEntry."Customer No.", CustLedgerEntry."Document No.", CustLedgerEntry."Transaction No.", OldLoadNo, '', '', true);
                    UpdateCustomerEntryFromApplications(CustLedgerEntry."Entry No.");
                end;
            until TempCustLedgerEntry.Next() = 0;
    end;




    [EventSubscriber(ObjectType::Codeunit, Codeunit::"VendEntry-Apply Posted Entries", OnAfterPostApplyVendLedgEntry, '', true, true)]
    local procedure VendEntryApplyPostedEntriesOnAfterPostApplyVendLedgEntry(VendorLedgerEntry: Record "Vendor Ledger Entry")
    begin
        UpdateLoadNosForAppliedVendorEntries(VendorLedgerEntry."Entry No.");
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"CustEntry-Apply Posted Entries", OnAfterPostApplyCustLedgEntry, '', true, true)]
    local procedure CustEntryApplyPostedEntriesOnAfterPostApplyCustLedgEntry(CustLedgerEntry: Record "Cust. Ledger Entry")
    begin
        UpdateLoadNosForAppliedCustomerEntries(CustLedgerEntry."Entry No.");
    end;


    // Invoices and credit memos keep their own load, also when they are blank. Each other entry gets its load from its own applications.
    local procedure UpdateLoadNosForAppliedVendorEntries(AppliedEntryNo: Integer)
    var
        TempVendorLedgerEntry: Record "Vendor Ledger Entry" temporary;
        VendEntryApplyPostedEntries: Codeunit "VendEntry-Apply Posted Entries";
    begin
        if not LoadNoFieldsExist(false) then
            exit;
        UpdateVendorEntryFromApplications(AppliedEntryNo);
        VendEntryApplyPostedEntries.GetAppliedVendLedgerEntries(TempVendorLedgerEntry, AppliedEntryNo);
        if TempVendorLedgerEntry.FindSet() then
            repeat
                if TempVendorLedgerEntry."Entry No." <> AppliedEntryNo then
                    UpdateVendorEntryFromApplications(TempVendorLedgerEntry."Entry No.");
            until TempVendorLedgerEntry.Next() = 0;
    end;

    local procedure UpdateVendorEntryFromApplications(EntryNo: Integer)
    var
        VendorLedgerEntry: Record "Vendor Ledger Entry";
        LoadNos: List of [Code[20]];
        LoadNo, OldLoadNo : Code[20];
        MultiLoadNo: Text;
        SeveralLoads: Boolean;
    begin
        if not VendorLedgerEntry.Get(EntryNo) then
            exit;
        if VendorLedgerEntry."Document Type" in [VendorLedgerEntry."Document Type"::Invoice, VendorLedgerEntry."Document Type"::"Credit Memo"] then
            exit;
        AppliedLoadNos.GetAppliedVendorLoadNos(EntryNo, LoadNos, SeveralLoads);
        if (LoadNos.Count() = 0) and not SeveralLoads then
            exit;
        LoadNo := AppliedLoadNos.SingleLoadNo(LoadNos, SeveralLoads);
        if LoadNo = '' then
            MultiLoadNo := LoadNoMgt.JoinLoadNos(LoadNos);
        OldLoadNo := PopulateEntryLoadNos.GetVendorLedgerEntryLoadNoValue(VendorLedgerEntry);
        if OldLoadNo <> LoadNo then begin
            PopulateEntryLoadNos.SetVendorLedgerEntryLoadNoValue(VendorLedgerEntry, LoadNo);
            VendorLedgerEntry.Modify(false);
        end;
        VendorLedgerEntry.CalcFields(Amount);
        SetEntryGLLoadNos(false, EntryNo, VendorLedgerEntry.Amount, VendorLedgerEntry."Vendor No.", VendorLedgerEntry."Document No.", VendorLedgerEntry."Transaction No.", OldLoadNo, LoadNo, MultiLoadNo, false);
    end;

    // Invoices and credit memos keep their own load, also when they are blank. Each other entry gets its load from its own applications.
    local procedure UpdateLoadNosForAppliedCustomerEntries(AppliedEntryNo: Integer)
    var
        TempCustLedgerEntry: Record "Cust. Ledger Entry" temporary;
        CustEntryApplyPostedEntries: Codeunit "CustEntry-Apply Posted Entries";
    begin
        if not LoadNoFieldsExist(true) then
            exit;
        UpdateCustomerEntryFromApplications(AppliedEntryNo);
        CustEntryApplyPostedEntries.GetAppliedCustLedgerEntries(TempCustLedgerEntry, AppliedEntryNo);
        if TempCustLedgerEntry.FindSet() then
            repeat
                if TempCustLedgerEntry."Entry No." <> AppliedEntryNo then
                    UpdateCustomerEntryFromApplications(TempCustLedgerEntry."Entry No.");
            until TempCustLedgerEntry.Next() = 0;
    end;

    local procedure UpdateCustomerEntryFromApplications(EntryNo: Integer)
    var
        CustLedgerEntry: Record "Cust. Ledger Entry";
        LoadNos: List of [Code[20]];
        LoadNo, OldLoadNo : Code[20];
        MultiLoadNo: Text;
        SeveralLoads: Boolean;
    begin
        if not CustLedgerEntry.Get(EntryNo) then
            exit;
        if CustLedgerEntry."Document Type" in [CustLedgerEntry."Document Type"::Invoice, CustLedgerEntry."Document Type"::"Credit Memo"] then
            exit;
        AppliedLoadNos.GetAppliedCustLoadNos(EntryNo, LoadNos, SeveralLoads);
        if (LoadNos.Count() = 0) and not SeveralLoads then
            exit;
        LoadNo := AppliedLoadNos.SingleLoadNo(LoadNos, SeveralLoads);
        if LoadNo = '' then
            MultiLoadNo := LoadNoMgt.JoinLoadNos(LoadNos);
        OldLoadNo := PopulateEntryLoadNos.GetCustLedgerEntryLoadNoValue(CustLedgerEntry);
        if OldLoadNo <> LoadNo then begin
            PopulateEntryLoadNos.SetCustLedgerEntryLoadNoValue(CustLedgerEntry, LoadNo);
            CustLedgerEntry.Modify(false);
        end;
        CustLedgerEntry.CalcFields(Amount);
        SetEntryGLLoadNos(true, EntryNo, CustLedgerEntry.Amount, CustLedgerEntry."Customer No.", CustLedgerEntry."Document No.", CustLedgerEntry."Transaction No.", OldLoadNo, LoadNo, MultiLoadNo, false);
    end;

    local procedure LoadNoFieldsExist(IsCustomer: Boolean): Boolean
    var
        RecRef: RecordRef;
        FieldsExist: Boolean;
    begin
        if IsCustomer then
            RecRef.Open(Database::"Cust. Ledger Entry")
        else
            RecRef.Open(Database::"Vendor Ledger Entry");
        if IsCustomer then
            FieldsExist := RecRef.FieldExist(PopulateEntryLoadNos.CustomerLedgerEntryLoadNoFieldNo())
        else
            FieldsExist := RecRef.FieldExist(PopulateEntryLoadNos.VendorLedgerEntryLoadNoFieldNo());
        RecRef.Close();
        if not FieldsExist then
            exit(false);

        RecRef.Open(Database::"G/L Entry");
        exit(RecRef.FieldExist(PopulateEntryLoadNos.GeneralLedgerEntryLoadNoFieldNo()));
    end;


    [EventSubscriber(ObjectType::Codeunit, Codeunit::"G/L Reg.-Gen. Ledger", OnBeforeRun, '', true, true)]
    local procedure GLRegGenLedgerOnBeforeRun(GLRegister: Record "G/L Register"; var IsHandled: Boolean)
    var
        GLEntry: Record "G/L Entry";
    begin
        exit;
        case GLRegister."No." of
            344120:
                begin
                    GLEntry.SetFilter("Entry No.", '%1..%2|%3', GLRegister."From Entry No.", GLRegister."To Entry No.", 3022288);
                    PAGE.Run(PAGE::"General Ledger Entries", GLEntry);
                    IsHandled := true;
                end;
            350395:
                begin
                    GLEntry.SetFilter("Entry No.", '%1..%2|%3..%4', GLRegister."From Entry No.", GLRegister."To Entry No.", 3022289, 3022314);
                    PAGE.Run(PAGE::"General Ledger Entries", GLEntry);
                    IsHandled := true;
                end;
        end;
    end;


    var
        SingleInstance: Codeunit "BA Single Instance";
        PopulateEntryLoadNos: Codeunit "BA Populate Entry Load Nos.";
        LoadNoMgt: Codeunit "BA Load No. Mgt.";
        AppliedLoadNos: Codeunit "BA Applied Load Nos.";
}