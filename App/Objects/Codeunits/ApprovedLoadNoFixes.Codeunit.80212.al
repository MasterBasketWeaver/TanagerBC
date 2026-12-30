codeunit 80212 "BA Approved Load No. Fixes"
{
    // The corrections the client approved on 2026-12-24, run once by the upgrade to 28.0.1.28.
    // An entry is changed only while it has the stated document number and still holds the stated load; anything
    // else is logged and left, so an environment without these entries is not touched.
    Access = Internal;
    Permissions = tabledata "G/L Entry" = rm,
        tabledata "Cust. Ledger Entry" = rm,
        tabledata "Vendor Ledger Entry" = rm,
        tabledata "BA Load No. Fix Log" = ri;

    var
        PopulateEntryLoadNos: Codeunit "BA Populate Entry Load Nos.";
        CompanyNameTok: Label 'Texas Transportation Group', Locked = true;


    procedure IsApprovedCompany(): Boolean
    begin
        exit(CompanyName() = CompanyNameTok);
    end;

    procedure CorrectApprovedEntries()
    begin
        if not IsApprovedCompany() then
            exit;
        CorrectEntries();
        ClearSettlements();
    end;

    // Entry No., Document No., Load No. before, Load No. after
    local procedure CorrectEntries()
    begin
        // Plan 1
        CorrectCustLedgerEntry(3445853, 'BRPY-2402-01', '1008958', '');
        CorrectGLEntry(3445853, 'BRPY-2402-01', 'AL-1009272', '');
        // Plan 2
        CorrectCustLedgerEntry(4021325, 'NIAGARA 12.21.2026', '', '1124200');
        CorrectGLEntry(4021325, 'NIAGARA 12.21.2026', '', '1124200');
        CorrectCustLedgerEntry(4021326, 'NIAGARA 12.21.2026', '', '1110770');
        CorrectGLEntry(4021326, 'NIAGARA 12.21.2026', '1184975', '1110770');
        CorrectCustLedgerEntry(4021327, 'NIAGARA 12.21.2026', '', '1146279');
        CorrectGLEntry(4021327, 'NIAGARA 12.21.2026', '1184975', '1146279');
        CorrectCustLedgerEntry(4021328, 'NIAGARA 12.21.2026', '', '1111831');
        CorrectGLEntry(4021328, 'NIAGARA 12.21.2026', '1184975', '1111831');
        CorrectCustLedgerEntry(4021336, 'NIAGARA 12.21.2026', '', '1126506');
        CorrectGLEntry(4021336, 'NIAGARA 12.21.2026', '1251489', '1126506');
        CorrectCustLedgerEntry(4021345, 'NIAGARA 12.21.2026', '', '1121720');
        CorrectGLEntry(4021345, 'NIAGARA 12.21.2026', '1184975', '1121720');
        CorrectCustLedgerEntry(4021351, 'NIAGARA 12.21.2026', '', '1146309');
        CorrectGLEntry(4021351, 'NIAGARA 12.21.2026', '1184975', '1146309');
        CorrectCustLedgerEntry(4021353, 'NIAGARA 12.21.2026', '', '1146862');
        CorrectGLEntry(4021353, 'NIAGARA 12.21.2026', '', '1146862');
        CorrectCustLedgerEntry(4021354, 'NIAGARA 12.21.2026', '', '1126974');
        CorrectGLEntry(4021354, 'NIAGARA 12.21.2026', '', '1126974');
        CorrectCustLedgerEntry(4021358, 'NIAGARA 12.21.2026', '', '1116425');
        CorrectGLEntry(4021358, 'NIAGARA 12.21.2026', '', '1116425');
        CorrectCustLedgerEntry(4023538, 'NIAGARA 12.22.2026', 'INV000002835', '1131943');
        CorrectGLEntry(4023538, 'NIAGARA 12.22.2026', 'INV000002835', '1131943');
        // Plan 2b_1056163
        CorrectCustLedgerEntry(4023943, 'CXL-1056163A', '', '1056163');
        CorrectGLEntry(4023943, 'CXL-1056163A', '1056163', '1056163');
        // Plan 3
        CorrectVendorLedgerEntry(4023993, 'VCH155288', 'VCH155288', '1245490');
        CorrectGLEntry(4023993, 'VCH155288', 'VCH155288', '1245490');
        CorrectGLEntry(4023991, 'VCH155288', 'VCH155288', '1245490');
        CorrectGLEntry(4023992, 'VCH155288', 'VCH155288', '1245490');
        CorrectVendorLedgerEntry(4024005, 'VCH155289', 'VCH155289', '1240516');
        CorrectGLEntry(4024005, 'VCH155289', 'VCH155289', '1240516');
        CorrectGLEntry(4024004, 'VCH155289', 'VCH155289', '1240516');
        CorrectVendorLedgerEntry(4024007, 'VCH155290', 'VCH155290', '1233930');
        CorrectGLEntry(4024007, 'VCH155290', 'VCH155290', '1233930');
        CorrectGLEntry(4024006, 'VCH155290', 'VCH155290', '1233930');
        // Plan 3b
        CorrectVendorLedgerEntry(4024881, '11869', 'VCH155289', '1240516');
        CorrectGLEntry(4024881, '11869', 'VCH155289', '1240516');
    end;

    // Driver settlements that cover several loads or none: Document No. of the invoice, Document No. of its payment
    local procedure ClearSettlements()
    begin
        ClearSettlement('VCH155292', '10512');
        ClearSettlement('VCH155424', '10498');
        ClearSettlement('VCH155425', '10535');
        ClearSettlement('VCH155426', '10526');
        ClearSettlement('VCH155427', '10528');
        ClearSettlement('VCH155428', '10533');
        ClearSettlement('VCH155429', '10532');
        ClearSettlement('VCH155430', '10534');
        ClearSettlement('VCH155431', '10519');
        ClearSettlement('VCH155432', '10517');
        ClearSettlement('VCH155433', '10518');
        ClearSettlement('VCH155434', '10531');
        ClearSettlement('VCH155435', '10516');
        ClearSettlement('VCH155436', '10522');
        ClearSettlement('VCH155437', '10521');
        ClearSettlement('VCH155438', '10527');
        ClearSettlement('VCH155439', '10520');
        ClearSettlement('VCH155440', '10524');
        ClearSettlement('VCH155441', '10523');
        ClearSettlement('VCH155442', '10515');
        ClearSettlement('VCH155443', '10525');
        ClearSettlement('VCH155444', '10513');
        ClearSettlement('VCH155445', '10510');
        ClearSettlement('VCH155446', '10529');
        ClearSettlement('VCH155447', '10504');
        ClearSettlement('VCH155448', '10507');
        ClearSettlement('VCH155449', '10502');
        ClearSettlement('VCH155450', '10514');
        ClearSettlement('VCH155451', '10500');
        ClearSettlement('VCH155452', '10499');
        ClearSettlement('VCH155453', '10505');
        ClearSettlement('VCH155454', '10508');
        ClearSettlement('VCH155455', '10511');
        ClearSettlement('VCH155456', '10503');
        ClearSettlement('VCH155457', '10509');
        ClearSettlement('VCH155458', '10506');
        ClearSettlement('VCH155459', '10497');
        ClearSettlement('VCH155460', '10530');
        ClearSettlement('VCH155461', '10501');
    end;

    // Both documents hold the settlement's own number as Load No. on all their entries.
    local procedure ClearSettlement(SettlementNo: Code[20]; PaymentNo: Code[20])
    begin
        ClearDocument(SettlementNo, SettlementNo);
        ClearDocument(PaymentNo, SettlementNo);
    end;

    local procedure ClearDocument(DocumentNo: Code[20]; SettlementNo: Code[20])
    var
        VendorLedgerEntry: Record "Vendor Ledger Entry";
        GLEntry: Record "G/L Entry";
    begin
        VendorLedgerEntry.SetLoadFields("Entry No.");
        VendorLedgerEntry.SetCurrentKey("Document No.");
        VendorLedgerEntry.SetRange("Document No.", DocumentNo);
        VendorLedgerEntry.SetRange("Entry No.", FirstSettlementEntryNo(), LastSettlementEntryNo());
        if VendorLedgerEntry.FindSet() then
            repeat
                CorrectVendorLedgerEntry(VendorLedgerEntry."Entry No.", DocumentNo, SettlementNo, '');
            until VendorLedgerEntry.Next() = 0
        else
            LogNotFound(Database::"Vendor Ledger Entry", 0, DocumentNo, SettlementNo, '');

        GLEntry.SetLoadFields("Entry No.");
        GLEntry.SetCurrentKey("Document No.", "Posting Date");
        GLEntry.SetRange("Document No.", DocumentNo);
        GLEntry.SetRange("Entry No.", FirstSettlementEntryNo(), LastSettlementEntryNo());
        if GLEntry.FindSet() then
            repeat
                CorrectGLEntry(GLEntry."Entry No.", DocumentNo, SettlementNo, '');
            until GLEntry.Next() = 0
        else
            LogNotFound(Database::"G/L Entry", 0, DocumentNo, SettlementNo, '');
    end;

    // The approved entries lie in this range; later entries of the same documents are not approved.
    local procedure FirstSettlementEntryNo(): Integer
    begin
        exit(4025301);
    end;

    local procedure LastSettlementEntryNo(): Integer
    begin
        exit(4026778);
    end;

    local procedure CorrectCustLedgerEntry(EntryNo: Integer; DocumentNo: Code[20]; ExpectedLoadNo: Code[20]; NewLoadNo: Code[20])
    var
        CustLedgerEntry: Record "Cust. Ledger Entry";
    begin
        CorrectEntry(
            Database::"Cust. Ledger Entry", CustLedgerEntry.FieldNo("Entry No."), CustLedgerEntry.FieldNo("Document No."),
            PopulateEntryLoadNos.CustomerLedgerEntryLoadNoFieldNo(), EntryNo, DocumentNo, ExpectedLoadNo, NewLoadNo);
    end;

    local procedure CorrectVendorLedgerEntry(EntryNo: Integer; DocumentNo: Code[20]; ExpectedLoadNo: Code[20]; NewLoadNo: Code[20])
    var
        VendorLedgerEntry: Record "Vendor Ledger Entry";
    begin
        CorrectEntry(
            Database::"Vendor Ledger Entry", VendorLedgerEntry.FieldNo("Entry No."), VendorLedgerEntry.FieldNo("Document No."),
            PopulateEntryLoadNos.VendorLedgerEntryLoadNoFieldNo(), EntryNo, DocumentNo, ExpectedLoadNo, NewLoadNo);
    end;

    procedure CorrectGLEntry(EntryNo: Integer; DocumentNo: Code[20]; ExpectedLoadNo: Code[20]; NewLoadNo: Code[20])
    var
        GLEntry: Record "G/L Entry";
    begin
        CorrectEntry(
            Database::"G/L Entry", GLEntry.FieldNo("Entry No."), GLEntry.FieldNo("Document No."),
            PopulateEntryLoadNos.GeneralLedgerEntryLoadNoFieldNo(), EntryNo, DocumentNo, ExpectedLoadNo, NewLoadNo);
    end;

    // Fills a blank Reason Code only; an existing one is logged and left.
    procedure FillGLEntryReasonCode(EntryNo: Integer; DocumentNo: Code[20]; NewReasonCode: Code[10])
    var
        GLEntry: Record "G/L Entry";
        LoadNoFixLog: Record "BA Load No. Fix Log";
    begin
        InitLog(LoadNoFixLog, Database::"G/L Entry", EntryNo, DocumentNo, '', '');
        LoadNoFixLog."New Reason Code" := NewReasonCode;
        GLEntry.ReadIsolation := IsolationLevel::UpdLock;
        if not GLEntry.Get(EntryNo) then begin
            LoadNoFixLog.Result := LoadNoFixLog.Result::"Skipped: Not Found";
            LoadNoFixLog.Insert(false);
            exit;
        end;
        LoadNoFixLog."Reason Code Before" := GLEntry."Reason Code";
        case true of
            GLEntry."Document No." <> DocumentNo:
                LoadNoFixLog.Result := LoadNoFixLog.Result::"Skipped: Other Document";
            GLEntry."Reason Code" = NewReasonCode:
                LoadNoFixLog.Result := LoadNoFixLog.Result::"Already Right";
            GLEntry."Reason Code" <> '':
                LoadNoFixLog.Result := LoadNoFixLog.Result::"Skipped: Other Reason Code";
            else begin
                GLEntry."Reason Code" := NewReasonCode;
                GLEntry.Modify(false);
                LoadNoFixLog.Result := LoadNoFixLog.Result::Changed;
            end;
        end;
        LoadNoFixLog."Reason Code After" := GLEntry."Reason Code";
        LoadNoFixLog.Insert(false);
    end;

    local procedure CorrectEntry(TableNo: Integer; EntryNoFieldNo: Integer; DocumentNoFieldNo: Integer; LoadNoFieldNo: Integer; EntryNo: Integer; DocumentNo: Code[20]; ExpectedLoadNo: Code[20]; NewLoadNo: Code[20])
    var
        LoadNoFixLog: Record "BA Load No. Fix Log";
        RecRef: RecordRef;
        CurrentDocumentNo, CurrentLoadNo : Code[20];
    begin
        RecRef.Open(TableNo);
        RecRef.ReadIsolation := IsolationLevel::UpdLock;
        RecRef.Field(EntryNoFieldNo).SetRange(EntryNo);
        // The Load No. field belongs to another app, which an environment may not have.
        if not RecRef.FieldExist(LoadNoFieldNo) or not RecRef.FindFirst() then begin
            LogNotFound(TableNo, EntryNo, DocumentNo, ExpectedLoadNo, NewLoadNo);
            exit;
        end;
        CurrentDocumentNo := RecRef.Field(DocumentNoFieldNo).Value();
        CurrentLoadNo := RecRef.Field(LoadNoFieldNo).Value();
        InitLog(LoadNoFixLog, TableNo, EntryNo, DocumentNo, ExpectedLoadNo, NewLoadNo);
        LoadNoFixLog."Load No. Before" := CurrentLoadNo;
        LoadNoFixLog."Load No. After" := CurrentLoadNo;
        case true of
            CurrentDocumentNo <> DocumentNo:
                LoadNoFixLog.Result := LoadNoFixLog.Result::"Skipped: Other Document";
            CurrentLoadNo = NewLoadNo:
                LoadNoFixLog.Result := LoadNoFixLog.Result::"Already Right";
            CurrentLoadNo <> ExpectedLoadNo:
                LoadNoFixLog.Result := LoadNoFixLog.Result::"Skipped: Other Load No.";
            else begin
                RecRef.Field(LoadNoFieldNo).Value(NewLoadNo);
                RecRef.Modify(false);
                LoadNoFixLog."Load No. After" := NewLoadNo;
                LoadNoFixLog.Result := LoadNoFixLog.Result::Changed;
            end;
        end;
        LoadNoFixLog.Insert(false);
    end;

    local procedure LogNotFound(TableNo: Integer; EntryNo: Integer; DocumentNo: Code[20]; ExpectedLoadNo: Code[20]; NewLoadNo: Code[20])
    var
        LoadNoFixLog: Record "BA Load No. Fix Log";
    begin
        InitLog(LoadNoFixLog, TableNo, EntryNo, DocumentNo, ExpectedLoadNo, NewLoadNo);
        LoadNoFixLog.Result := LoadNoFixLog.Result::"Skipped: Not Found";
        LoadNoFixLog.Insert(false);
    end;

    local procedure InitLog(var LoadNoFixLog: Record "BA Load No. Fix Log"; TableNo: Integer; EntryNo: Integer; DocumentNo: Code[20]; ExpectedLoadNo: Code[20]; NewLoadNo: Code[20])
    begin
        LoadNoFixLog.Init();
        LoadNoFixLog."Table No." := TableNo;
        LoadNoFixLog."Ledger Entry No." := EntryNo;
        LoadNoFixLog."Document No." := DocumentNo;
        LoadNoFixLog."Expected Load No." := ExpectedLoadNo;
        LoadNoFixLog."New Load No." := NewLoadNo;
    end;
}
