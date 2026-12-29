codeunit 80207 "BA Load No. Corrections"
{
    // Corrects the Load No. of one ledger entry, its document's G/L entries and its credit memo header.
    // The caller states the value it expects to replace, so a value that changed since the list was made is
    // reported instead of overwritten, and a rerun changes nothing.
    Permissions = tabledata "G/L Entry" = rm;

    var
        PopulateEntryLoadNos: Codeunit "BA Populate Entry Load Nos.";
        LoadNoMgt: Codeunit "BA Load No. Mgt.";
        ResultLines: TextBuilder;
        DocumentNo, ExpectedLoadNo, NewLoadNo : Code[20];
        ClearLoadNo, DryRun : Boolean;
        UpdatedCount, UnchangedCount, SkippedCount : Integer;
        UpdatedTxt: Label '%1 %2: %3 -> %4 updated', Locked = true;
        WouldUpdateTxt: Label '%1 %2: %3 -> %4 (dry run)', Locked = true;
        UnchangedTxt: Label '%1 %2: already %3', Locked = true;
        UnexpectedValueTxt: Label '%1 %2: skipped, current %3 is not an expected value', Locked = true;
        OtherDocumentErr: Label '%1 belongs to document %2, not %3.', Comment = '%1 = Ledger entry, %2 = Actual document no., %3 = Requested document no.';
        GLEntryTxt: Label 'G/L Entry %1', Locked = true;
        CustLedgerEntryTxt: Label 'Cust. Ledger Entry %1', Locked = true;
        VendorLedgerEntryTxt: Label 'Vendor Ledger Entry %1', Locked = true;
        SalesCrMemoHeaderTxt: Label 'Sales Cr.Memo Header', Locked = true;
        PurchCrMemoHdrTxt: Label 'Purch. Cr. Memo Hdr.', Locked = true;


    procedure Run(var LoadNoCorrection: Record "BA Load No. Correction")
    begin
        LoadNoCorrection.TestField("Ledger Entry No.");
        LoadNoCorrection.TestField("Document No.");
        ClearLoadNo := LoadNoCorrection."Clear Load No.";
        case true of
            LoadNoCorrection."New Reason Code" <> '':
                CheckReasonCodeRequest(LoadNoCorrection);
            ClearLoadNo:
                CheckClearRequest(LoadNoCorrection);
            else
                LoadNoCorrection.TestField("New Load No.");
        end;
        DocumentNo := LoadNoCorrection."Document No.";
        ExpectedLoadNo := LoadNoCorrection."Expected Load No.";
        NewLoadNo := LoadNoCorrection."New Load No.";
        DryRun := LoadNoCorrection."Dry Run";
        Clear(ResultLines);
        UpdatedCount := 0;
        UnchangedCount := 0;
        SkippedCount := 0;

        case LoadNoCorrection.Ledger of
            LoadNoCorrection.Ledger::GLEntry:
                if LoadNoCorrection."New Reason Code" <> '' then
                    FillReasonCode(LoadNoCorrection."Ledger Entry No.", LoadNoCorrection."New Reason Code")
                else
                    CorrectSingleGLEntry(LoadNoCorrection."Ledger Entry No.");
            LoadNoCorrection.Ledger::Customer:
                CorrectCustLedgerEntry(LoadNoCorrection."Ledger Entry No.");
            LoadNoCorrection.Ledger::Vendor:
                CorrectVendorLedgerEntry(LoadNoCorrection."Ledger Entry No.");
            else
                LoadNoCorrection.FieldError(Ledger);
        end;

        LoadNoCorrection."Updated Count" := UpdatedCount;
        LoadNoCorrection."Unchanged Count" := UnchangedCount;
        LoadNoCorrection."Skipped Count" := SkippedCount;
        LoadNoCorrection.SetResult(ResultLines.ToText());
    end;

    // Clearing has its own switch so that a forgotten New Load No. still fails.
    local procedure CheckClearRequest(LoadNoCorrection: Record "BA Load No. Correction")
    begin
        LoadNoCorrection.TestField(Ledger, LoadNoCorrection.Ledger::GLEntry);
        LoadNoCorrection.TestField("New Load No.", '');
        LoadNoCorrection.TestField("Expected Load No.");
    end;

    // One request changes one field, so a Reason Code request can't also change the Load No.
    local procedure CheckReasonCodeRequest(LoadNoCorrection: Record "BA Load No. Correction")
    var
        ReasonCode: Record "Reason Code";
    begin
        LoadNoCorrection.TestField(Ledger, LoadNoCorrection.Ledger::GLEntry);
        LoadNoCorrection.TestField("Expected Load No.", '');
        LoadNoCorrection.TestField("New Load No.", '');
        LoadNoCorrection.TestField("Clear Load No.", false);
        ReasonCode.Get(LoadNoCorrection."New Reason Code");
    end;

    local procedure CorrectCustLedgerEntry(EntryNo: Integer)
    var
        CustLedgerEntry: Record "Cust. Ledger Entry";
        SalesCrMemoHeader: Record "Sales Cr.Memo Header";
        Target: Text;
    begin
        Target := StrSubstNo(CustLedgerEntryTxt, EntryNo);
        CustLedgerEntry.Get(EntryNo);
        CheckDocumentNo(Target, CustLedgerEntry."Document No.");
        if not NeedsUpdate(Target, PopulateEntryLoadNos.GetCustLedgerEntryLoadNoValue(CustLedgerEntry)) then begin
            if SkippedCount > 0 then
                exit;
        end else
            if not DryRun then
                LoadNoMgt.SetCustLedgerEntryLoadNo(EntryNo, NewLoadNo);

        CorrectGLEntries(CustLedgerEntry."Transaction No.");
        if CustLedgerEntry."Document Type" <> CustLedgerEntry."Document Type"::"Credit Memo" then
            exit;
        if SalesCrMemoHeader.Get(DocumentNo) then
            if NeedsUpdate(SalesCrMemoHeaderTxt, LoadNoMgt.GetSalesCrMemoHeaderLoadNo(SalesCrMemoHeader)) then
                if not DryRun then
                    LoadNoMgt.SetSalesCrMemoLoadNo(DocumentNo, NewLoadNo);
    end;

    local procedure CorrectVendorLedgerEntry(EntryNo: Integer)
    var
        VendorLedgerEntry: Record "Vendor Ledger Entry";
        PurchCrMemoHdr: Record "Purch. Cr. Memo Hdr.";
        Target: Text;
    begin
        Target := StrSubstNo(VendorLedgerEntryTxt, EntryNo);
        VendorLedgerEntry.Get(EntryNo);
        CheckDocumentNo(Target, VendorLedgerEntry."Document No.");
        if not NeedsUpdate(Target, PopulateEntryLoadNos.GetVendorLedgerEntryLoadNoValue(VendorLedgerEntry)) then begin
            if SkippedCount > 0 then
                exit;
        end else
            if not DryRun then
                LoadNoMgt.SetVendorLedgerEntryLoadNo(EntryNo, NewLoadNo);

        CorrectGLEntries(VendorLedgerEntry."Transaction No.");
        if VendorLedgerEntry."Document Type" <> VendorLedgerEntry."Document Type"::"Credit Memo" then
            exit;
        if PurchCrMemoHdr.Get(DocumentNo) then
            if NeedsUpdate(PurchCrMemoHdrTxt, LoadNoMgt.GetPurchCrMemoHeaderLoadNo(PurchCrMemoHdr)) then
                if not DryRun then
                    LoadNoMgt.SetPurchCrMemoLoadNo(DocumentNo, NewLoadNo);
    end;

    local procedure CorrectGLEntries(TransactionNo: Integer)
    var
        GLEntry, GLEntry2 : Record "G/L Entry";
    begin
        GLEntry.SetCurrentKey("Transaction No.");
        GLEntry.SetRange("Transaction No.", TransactionNo);
        GLEntry.SetRange("Document No.", DocumentNo);
        if GLEntry.FindSet() then
            repeat
                if NeedsUpdate(StrSubstNo(GLEntryTxt, GLEntry."Entry No."), PopulateEntryLoadNos.GetGeneralLedgerEntryLoadNoValue(GLEntry)) then
                    if not DryRun then begin
                        GLEntry2.Get(GLEntry."Entry No.");
                        PopulateEntryLoadNos.SetGeneralLedgerEntryLoadNoValue(GLEntry2, NewLoadNo);
                        GLEntry2.Modify(false);
                    end;
            until GLEntry.Next() = 0;
    end;

    // One payment document can pay several loads, so its G/L entries need different values.
    local procedure CorrectSingleGLEntry(EntryNo: Integer)
    var
        GLEntry: Record "G/L Entry";
        Target: Text;
    begin
        Target := StrSubstNo(GLEntryTxt, EntryNo);
        GLEntry.Get(EntryNo);
        CheckDocumentNo(Target, GLEntry."Document No.");
        if NeedsUpdate(Target, PopulateEntryLoadNos.GetGeneralLedgerEntryLoadNoValue(GLEntry)) then
            if not DryRun then begin
                PopulateEntryLoadNos.SetGeneralLedgerEntryLoadNoValue(GLEntry, NewLoadNo);
                GLEntry.Modify(false);
            end;
    end;

    // Fills a blank Reason Code only; an existing one is reported, never replaced.
    local procedure FillReasonCode(EntryNo: Integer; NewReasonCode: Code[10])
    var
        GLEntry: Record "G/L Entry";
        Target: Text;
    begin
        Target := StrSubstNo(GLEntryTxt, EntryNo);
        GLEntry.Get(EntryNo);
        CheckDocumentNo(Target, GLEntry."Document No.");
        case GLEntry."Reason Code" of
            NewReasonCode:
                begin
                    UnchangedCount += 1;
                    ResultLines.AppendLine(StrSubstNo(UnchangedTxt, Target, DocumentNo, NewReasonCode));
                end;
            '':
                begin
                    UpdatedCount += 1;
                    if DryRun then begin
                        ResultLines.AppendLine(StrSubstNo(WouldUpdateTxt, Target, DocumentNo, '', NewReasonCode));
                        exit;
                    end;
                    GLEntry."Reason Code" := NewReasonCode;
                    GLEntry.Modify(false);
                    ResultLines.AppendLine(StrSubstNo(UpdatedTxt, Target, DocumentNo, '', NewReasonCode));
                end;
            else begin
                SkippedCount += 1;
                ResultLines.AppendLine(StrSubstNo(UnexpectedValueTxt, Target, DocumentNo, GLEntry."Reason Code"));
            end;
        end;
    end;

    local procedure CheckDocumentNo(Target: Text; ActualDocumentNo: Code[20])
    begin
        if ActualDocumentNo <> DocumentNo then
            Error(OtherDocumentErr, Target, ActualDocumentNo, DocumentNo);
    end;

    local procedure NeedsUpdate(Target: Text; CurrentLoadNo: Code[20]): Boolean
    begin
        if CurrentLoadNo = NewLoadNo then begin
            UnchangedCount += 1;
            ResultLines.AppendLine(StrSubstNo(UnchangedTxt, Target, DocumentNo, NewLoadNo));
            exit(false);
        end;
        if not IsExpected(CurrentLoadNo) then begin
            SkippedCount += 1;
            ResultLines.AppendLine(StrSubstNo(UnexpectedValueTxt, Target, DocumentNo, CurrentLoadNo));
            exit(false);
        end;
        UpdatedCount += 1;
        if DryRun then
            ResultLines.AppendLine(StrSubstNo(WouldUpdateTxt, Target, DocumentNo, CurrentLoadNo, NewLoadNo))
        else
            ResultLines.AppendLine(StrSubstNo(UpdatedTxt, Target, DocumentNo, CurrentLoadNo, NewLoadNo));
        exit(true);
    end;

    // G/L entries and headers can hold a different wrong value than the ledger entry: blank, the document's own
    // number, or the new load with a suffix. Clearing replaces only the stated value.
    local procedure IsExpected(CurrentLoadNo: Code[20]): Boolean
    begin
        if ClearLoadNo then
            exit(CurrentLoadNo = ExpectedLoadNo);
        if CurrentLoadNo in ['', ExpectedLoadNo, DocumentNo] then
            exit(true);
        exit(LoadNoMgt.StripLoadNoSuffix(CurrentLoadNo) = NewLoadNo);
    end;
}
