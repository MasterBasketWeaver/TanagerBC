codeunit 80207 "BA Load No. Corrections"
{
    // One-time Load No. corrections for the documents listed in Corrections (user request 2026-12-21).
    // Each target is re-read and written only when its current value is one of the expected wrong values
    // and the posted document itself shows the new load, so a rerun changes nothing.
    Permissions = tabledata "Cust. Ledger Entry" = rm,
        tabledata "G/L Entry" = rm,
        tabledata "Sales Cr.Memo Header" = rm;

    var
        PopulateEntryLoadNos: Codeunit "BA Populate Entry Load Nos.";
        LoadNoMgt: Codeunit "BA Load No. Mgt.";
        ResultLines: TextBuilder;
        IncludeGLEntries, DryRun : Boolean;
        UpdatedCount, UnchangedCount, SkippedCount : Integer;
        UpdatedTxt: Label '%1 %2: %3 -> %4 updated', Locked = true;
        WouldUpdateTxt: Label '%1 %2: %3 -> %4 (dry run)', Locked = true;
        UnchangedTxt: Label '%1 %2: already %3', Locked = true;
        UnexpectedValueTxt: Label '%1 %2: skipped, current %3 is not an expected value', Locked = true;
        NotFoundTxt: Label '%1 %2: skipped, not found', Locked = true;
        OtherDocumentTxt: Label '%1 %2: skipped, belongs to %3', Locked = true;
        DocumentShowsTxt: Label '%1 %2: skipped, document %3 shows load %4', Locked = true;
        GLEntriesTxt: Label 'G/L %1 (transaction %2)', Locked = true;
        CustLedgerEntryTxt: Label 'CLE %1', Locked = true;
        SalesCrMemoHeaderTxt: Label 'Sales Cr.Memo Header', Locked = true;


    procedure Run(var LoadNoCorrection: Record "BA Load No. Correction")
    begin
        IncludeGLEntries := LoadNoCorrection."Include G/L Entries";
        DryRun := LoadNoCorrection."Dry Run";
        Clear(ResultLines);
        UpdatedCount := 0;
        UnchangedCount := 0;
        SkippedCount := 0;

        ApprovedCorrections();
        if LoadNoCorrection."Include Extra Documents" then
            ExtraDocumentCorrections();

        LoadNoCorrection."Updated Count" := UpdatedCount;
        LoadNoCorrection."Unchanged Count" := UnchangedCount;
        LoadNoCorrection."Skipped Count" := SkippedCount;
        LoadNoCorrection.SetResult(ResultLines.ToText());
    end;

    // Brief item 2. Expected values: the value read in MCSandbox_Dec_21_2026 on 2026-12-21 and the value the
    // request quoted; a blank is filled too.
    local procedure ApprovedCorrections()
    begin
        CorrectCustLedgerEntry(4018658, 'PSI-00058597', 'INV000002871', '1061340');
        CorrectCustLedgerEntry(4018666, 'PSI-00058599', '1249359-1', '1249359');
        CorrectCustLedgerEntry(4019280, 'PSI-00058664', 'INV000002873', '1084569');
        CorrectCustLedgerEntry(4019298, 'PSI-00058670', 'INV000002874', '1007568');
        CorrectCustLedgerEntry(4019300, 'PSI-00058671', 'INV000002875', '1083974');
        CorrectCustLedgerEntry(4019302, 'PSI-00058672', 'INV000002876', '1084830');
        CorrectCustLedgerEntry(4019304, 'PSI-00058673', 'INV000002877', '1085347');
        CorrectCustLedgerEntry(4019306, 'PSI-00058674', 'INV000002878', '1086196');
        CorrectCustLedgerEntry(4019308, 'PSI-00058675', 'INV000002879', '1095392');

        CorrectWriteOffCreditMemo(4015147, 'CM002107', 'INV000002874|1007568-WO', '1007568');
        CorrectWriteOffCreditMemo(4015149, 'CM002108', '1056990-WO', '1056990');
        CorrectWriteOffCreditMemo(4015151, 'CM002109', 'INV000002875|1083974-WO', '1083974');
        CorrectWriteOffCreditMemo(4015153, 'CM002110', 'INV000002873|1084569-WO', '1084569');
        CorrectWriteOffCreditMemo(4015155, 'CM002111', 'INV000002876|1084830-WO', '1084830');
        CorrectWriteOffCreditMemo(4015157, 'CM002112', 'INV000002877|1085347-WO', '1085347');
        CorrectWriteOffCreditMemo(4015159, 'CM002113', 'INV000002878|1086196-WO', '1086196');
        CorrectWriteOffCreditMemo(4015161, 'CM002114', 'INV000002879|1095392-WO', '1095392');
        CorrectWriteOffCreditMemo(4015163, 'CM002115', '1107979-WO', '1107979');
        CorrectWriteOffCreditMemo(4015165, 'CM002116', '1144714-WO', '1144714');
        CorrectWriteOffCreditMemo(4015167, 'CM002117', '1153465-WO', '1153465');
    end;

    // Same load 1249359, same suffix problem, not in the request: only with "Include Extra Documents".
    local procedure ExtraDocumentCorrections()
    begin
        CorrectWriteOffCreditMemo(4018751, 'CM002130', '1249359-1', '1249359');
        CorrectCustLedgerEntry(4018754, 'PSI-00058628', '1249359-2', '1249359');
    end;

    local procedure CorrectWriteOffCreditMemo(EntryNo: Integer; DocumentNo: Code[20]; ExpectedValues: Text; NewLoadNo: Code[20])
    begin
        CorrectCustLedgerEntry(EntryNo, DocumentNo, ExpectedValues, NewLoadNo);
        CorrectSalesCrMemoHeader(DocumentNo, ExpectedValues, NewLoadNo);
    end;

    local procedure CorrectCustLedgerEntry(EntryNo: Integer; DocumentNo: Code[20]; ExpectedValues: Text; NewLoadNo: Code[20])
    var
        CustLedgerEntry: Record "Cust. Ledger Entry";
        Target: Text;
        CurrentLoadNo, DocumentLoadNo : Code[20];
    begin
        Target := StrSubstNo(CustLedgerEntryTxt, EntryNo);
        if not CustLedgerEntry.Get(EntryNo) then begin
            AddSkipped(StrSubstNo(NotFoundTxt, Target, DocumentNo));
            exit;
        end;
        if CustLedgerEntry."Document No." <> DocumentNo then begin
            AddSkipped(StrSubstNo(OtherDocumentTxt, Target, DocumentNo, CustLedgerEntry."Document No."));
            exit;
        end;
        DocumentLoadNo := DocumentShowsLoadNo(CustLedgerEntry);
        if DocumentLoadNo <> NewLoadNo then begin
            AddSkipped(StrSubstNo(DocumentShowsTxt, Target, DocumentNo, DocumentNo, DocumentLoadNo));
            exit;
        end;

        CurrentLoadNo := PopulateEntryLoadNos.GetCustLedgerEntryLoadNoValue(CustLedgerEntry);
        if CurrentLoadNo = NewLoadNo then
            AddUnchanged(StrSubstNo(UnchangedTxt, Target, DocumentNo, NewLoadNo))
        else
            if IsExpected(CurrentLoadNo, ExpectedValues) then begin
                if not DryRun then begin
                    PopulateEntryLoadNos.SetCustLedgerEntryLoadNoValue(CustLedgerEntry, NewLoadNo);
                    CustLedgerEntry.Modify(false);
                end;
                AddUpdated(Target, DocumentNo, CurrentLoadNo, NewLoadNo);
            end else
                AddSkipped(StrSubstNo(UnexpectedValueTxt, Target, DocumentNo, CurrentLoadNo));

        if IncludeGLEntries then
            CorrectGLEntries(CustLedgerEntry, ExpectedValues, NewLoadNo);
    end;

    local procedure CorrectGLEntries(CustLedgerEntry: Record "Cust. Ledger Entry"; ExpectedValues: Text; NewLoadNo: Code[20])
    var
        GLEntry: Record "G/L Entry";
        RecRef: RecordRef;
        Target: Text;
        CurrentLoadNo: Code[20];
    begin
        GLEntry.SetCurrentKey("Transaction No.");
        GLEntry.SetRange("Transaction No.", CustLedgerEntry."Transaction No.");
        GLEntry.SetRange("Document No.", CustLedgerEntry."Document No.");
        RecRef.GetTable(GLEntry);
        if not RecRef.FieldExist(PopulateEntryLoadNos.GeneralLedgerEntryLoadNoFieldNo()) then
            exit;
        if RecRef.FindSet(true) then
            repeat
                Target := StrSubstNo(GLEntriesTxt, Format(RecRef.Field(GLEntry.FieldNo("Entry No.")).Value()), CustLedgerEntry."Transaction No.");
                CurrentLoadNo := Format(RecRef.Field(PopulateEntryLoadNos.GeneralLedgerEntryLoadNoFieldNo()).Value());
                if CurrentLoadNo = NewLoadNo then
                    AddUnchanged(StrSubstNo(UnchangedTxt, Target, CustLedgerEntry."Document No.", NewLoadNo))
                else
                    if IsExpected(CurrentLoadNo, ExpectedValues) then begin
                        if not DryRun then begin
                            RecRef.Field(PopulateEntryLoadNos.GeneralLedgerEntryLoadNoFieldNo()).Value(NewLoadNo);
                            RecRef.Modify(false);
                        end;
                        AddUpdated(Target, CustLedgerEntry."Document No.", CurrentLoadNo, NewLoadNo);
                    end else
                        AddSkipped(StrSubstNo(UnexpectedValueTxt, Target, CustLedgerEntry."Document No.", CurrentLoadNo));
            until RecRef.Next() = 0;
        RecRef.Close();
    end;

    local procedure CorrectSalesCrMemoHeader(DocumentNo: Code[20]; ExpectedValues: Text; NewLoadNo: Code[20])
    var
        SalesCrMemoHeader: Record "Sales Cr.Memo Header";
        Target: Text;
        CurrentLoadNo, DocumentLoadNo : Code[20];
    begin
        Target := SalesCrMemoHeaderTxt;
        if not SalesCrMemoHeader.Get(DocumentNo) then begin
            AddSkipped(StrSubstNo(NotFoundTxt, Target, DocumentNo));
            exit;
        end;
        DocumentLoadNo := LoadNoMgt.ResolveSalesCrMemoLoadNo(SalesCrMemoHeader);
        if DocumentLoadNo <> NewLoadNo then begin
            AddSkipped(StrSubstNo(DocumentShowsTxt, Target, DocumentNo, DocumentNo, DocumentLoadNo));
            exit;
        end;
        CurrentLoadNo := LoadNoMgt.GetSalesCrMemoHeaderLoadNo(SalesCrMemoHeader);
        if CurrentLoadNo = NewLoadNo then begin
            AddUnchanged(StrSubstNo(UnchangedTxt, Target, DocumentNo, NewLoadNo));
            exit;
        end;
        if not IsExpected(CurrentLoadNo, ExpectedValues) then begin
            AddSkipped(StrSubstNo(UnexpectedValueTxt, Target, DocumentNo, CurrentLoadNo));
            exit;
        end;
        if not DryRun then
            LoadNoMgt.SetSalesCrMemoLoadNo(DocumentNo, NewLoadNo);
        AddUpdated(Target, DocumentNo, CurrentLoadNo, NewLoadNo);
    end;

    local procedure DocumentShowsLoadNo(CustLedgerEntry: Record "Cust. Ledger Entry"): Code[20]
    var
        SalesInvoiceHeader: Record "Sales Invoice Header";
        SalesCrMemoHeader: Record "Sales Cr.Memo Header";
    begin
        case CustLedgerEntry."Document Type" of
            CustLedgerEntry."Document Type"::Invoice:
                if SalesInvoiceHeader.Get(CustLedgerEntry."Document No.") then
                    exit(LoadNoMgt.ResolveSalesInvoiceLoadNo(SalesInvoiceHeader));
            CustLedgerEntry."Document Type"::"Credit Memo":
                if SalesCrMemoHeader.Get(CustLedgerEntry."Document No.") then
                    exit(LoadNoMgt.ResolveSalesCrMemoLoadNo(SalesCrMemoHeader));
        end;
        exit('');
    end;

    local procedure IsExpected(CurrentLoadNo: Code[20]; ExpectedValues: Text): Boolean
    begin
        if CurrentLoadNo = '' then
            exit(true);
        exit(ExpectedValues.Split('|').Contains(CurrentLoadNo));
    end;

    local procedure AddUpdated(Target: Text; DocumentNo: Code[20]; OldLoadNo: Code[20]; NewLoadNo: Code[20])
    begin
        UpdatedCount += 1;
        if DryRun then
            ResultLines.AppendLine(StrSubstNo(WouldUpdateTxt, Target, DocumentNo, OldLoadNo, NewLoadNo))
        else
            ResultLines.AppendLine(StrSubstNo(UpdatedTxt, Target, DocumentNo, OldLoadNo, NewLoadNo));
    end;

    local procedure AddUnchanged(Line: Text)
    begin
        UnchangedCount += 1;
        ResultLines.AppendLine(Line);
    end;

    local procedure AddSkipped(Line: Text)
    begin
        SkippedCount += 1;
        ResultLines.AppendLine(Line);
    end;
}
