codeunit 80208 "BA Fill Payment Load Nos."
{
    // Fills the blank Load No. of vendor payments from the invoices they are applied to, never replacing a value, and
    // completes the Multi-Load No. of payments that cover several loads.
    Permissions = tabledata "Vendor Ledger Entry" = rm,
        tabledata "G/L Entry" = rm,
        tabledata "Detailed Vendor Ledg. Entry" = r,
        tabledata "Cust. Ledger Entry" = r,
        tabledata "Source Code Setup" = r;

    var
        SourceCodeSetup: Record "Source Code Setup";
        PopulateEntryLoadNos: Codeunit "BA Populate Entry Load Nos.";
        LoadNoMgt: Codeunit "BA Load No. Mgt.";
        FilledTok: Label 'Filled', Locked = true;
        SeveralLoadsTok: Label 'SeveralLoads', Locked = true;
        InvoiceWithoutLoadTok: Label 'InvoiceWithoutLoad', Locked = true;
        NoAppliedInvoiceTok: Label 'NoAppliedInvoice', Locked = true;
        VoidTok: Label 'Void', Locked = true;
        ReversedTok: Label 'Reversed', Locked = true;
        CompleteTok: Label 'Complete', Locked = true;
        UnexpectedLoadTok: Label 'UnexpectedLoad', Locked = true;
        NotSeveralLoadsTok: Label 'NotSeveralLoads', Locked = true;
        HasLoadNoTok: Label 'HasLoadNo', Locked = true;
        NoGLEntryTok: Label 'NoGLEntry', Locked = true;
        MultiLoadNoTooLongErr: Label 'The Multi-Load No. of vendor ledger entry %1 is longer than %2 characters.', Comment = '%1 = Entry number, %2 = Maximum length';
        BatchSizeErr: Label 'The batch size must be between 1 and %1.', Comment = '%1 = Largest batch size';
        LoadNoFieldMissingErr: Label 'The Load No. fields do not exist in this environment.';


    // Cost per call: a range of at most EntryRangePerCall entry numbers is searched for blank payments, and at most
    // Batch Size payments are worked out through indexed reads, so a full run costs one pass over the ledger.
    procedure Run(var PaymentLoadNoFill: Record "BA Payment Load No. Fill"): Text
    var
        VendorLedgerEntry: Record "Vendor Ledger Entry";
        EntryNos: List of [Integer];
        Results: JsonArray;
        EntryNo: Integer;
        ResultText: Text;
    begin
        if (PaymentLoadNoFill."Batch Size" < 1) or (PaymentLoadNoFill."Batch Size" > MaxBatchSize()) then
            Error(BatchSizeErr, MaxBatchSize());
        CheckLoadNoFields();
        SourceCodeSetup.Get();

        FindBlankPayments(PaymentLoadNoFill, EntryNos);
        foreach EntryNo in EntryNos do begin
            VendorLedgerEntry.Get(EntryNo);
            Results.Add(FillPayment(VendorLedgerEntry, PaymentLoadNoFill));
        end;
        PaymentLoadNoFill."Payment Count" := EntryNos.Count();
        Results.WriteTo(ResultText);
        exit(ResultText);
    end;

    local procedure FindBlankPayments(var PaymentLoadNoFill: Record "BA Payment Load No. Fill"; var EntryNos: List of [Integer])
    var
        VendorLedgerEntry: Record "Vendor Ledger Entry";
        LastEntryNo, ToEntryNo : Integer;
    begin
        VendorLedgerEntry.SetLoadFields("Entry No.");
        if VendorLedgerEntry.FindLast() then
            LastEntryNo := VendorLedgerEntry."Entry No.";
        ToEntryNo := PaymentLoadNoFill."From Entry No." + EntryRangePerCall() - 1;

        PopulateEntryLoadNos.SetVendorLedgerEntryLoadNoFilter(VendorLedgerEntry, '%1', '');
        VendorLedgerEntry.SetRange("Entry No.", PaymentLoadNoFill."From Entry No.", ToEntryNo);
        VendorLedgerEntry.SetRange("Document Type", VendorLedgerEntry."Document Type"::Payment);
        if VendorLedgerEntry.FindSet() then
            repeat
                EntryNos.Add(VendorLedgerEntry."Entry No.");
            until (EntryNos.Count() = PaymentLoadNoFill."Batch Size") or (VendorLedgerEntry.Next() = 0);

        if EntryNos.Count() = PaymentLoadNoFill."Batch Size" then
            ToEntryNo := EntryNos.Get(EntryNos.Count());
        PaymentLoadNoFill."Next Entry No." := ToEntryNo + 1;
        PaymentLoadNoFill.Finished := ToEntryNo >= LastEntryNo;
    end;

    local procedure FillPayment(VendorLedgerEntry: Record "Vendor Ledger Entry"; var PaymentLoadNoFill: Record "BA Payment Load No. Fill") Result: JsonObject
    var
        LoadNo: Code[20];
        Outcome: Text;
        Applied, GLFilled, GLLeft : JsonArray;
    begin
        LoadNo := FindPaymentLoadNo(VendorLedgerEntry, Outcome, Applied);
        Result.Add('entryNo', VendorLedgerEntry."Entry No.");
        Result.Add('documentNo', VendorLedgerEntry."Document No.");
        Result.Add('outcome', Outcome);
        Result.Add('loadNo', LoadNo);
        Result.Add('applied', Applied);
        if LoadNo = '' then
            exit;

        FillGLEntries(VendorLedgerEntry, LoadNo, PaymentLoadNoFill."Dry Run", GLFilled, GLLeft);
        Result.Add('glFilled', GLFilled);
        Result.Add('glLeft', GLLeft);
        if not PaymentLoadNoFill."Dry Run" then
            FillVendorLedgerEntry(VendorLedgerEntry."Entry No.", LoadNo);
        PaymentLoadNoFill."Filled Count" += 1;
    end;

    local procedure FindPaymentLoadNo(VendorLedgerEntry: Record "Vendor Ledger Entry"; var Outcome: Text; var Applied: JsonArray): Code[20]
    var
        VendorLedgerEntry2: Record "Vendor Ledger Entry";
        AppliedEntryNos: List of [Integer];
        LoadNos: List of [Code[20]];
        InvoiceLoadNo: Code[20];
        EntryNo: Integer;
        HasInvoice: Boolean;
    begin
        FindAppliedEntries(VendorLedgerEntry."Entry No.", AppliedEntryNos);
        foreach EntryNo in AppliedEntryNos do
            if VendorLedgerEntry2.Get(EntryNo) then begin
                InvoiceLoadNo := PopulateEntryLoadNos.GetVendorLedgerEntryLoadNoValue(VendorLedgerEntry2);
                Applied.Add(DescribeEntry(VendorLedgerEntry2, InvoiceLoadNo));
                if VendorLedgerEntry2."Document Type" = VendorLedgerEntry2."Document Type"::Invoice then begin
                    HasInvoice := true;
                    if LoadNoMgt.IsLoadNo(InvoiceLoadNo, VendorLedgerEntry2."Document No.") then
                        if not LoadNos.Contains(InvoiceLoadNo) then
                            LoadNos.Add(InvoiceLoadNo);
                end;
            end;

        case true of
            VendorLedgerEntry.Reversed, VendorLedgerEntry."Source Code" = SourceCodeSetup.Reversal:
                Outcome := ReversedTok;
            VendorLedgerEntry."Source Code" = SourceCodeSetup."Financially Voided Check":
                Outcome := VoidTok;
            not HasInvoice:
                Outcome := NoAppliedInvoiceTok;
            LoadNos.Count() = 0:
                Outcome := InvoiceWithoutLoadTok;
            LoadNos.Count() > 1:
                Outcome := SeveralLoadsTok;
            else begin
                Outcome := FilledTok;
                exit(LoadNos.Get(1));
            end;
        end;
        exit('');
    end;

    // Same logic as page "Applied Vendor Entries": both sides of every application that has not been unapplied.
    local procedure FindAppliedEntries(EntryNo: Integer; var AppliedEntryNos: List of [Integer])
    var
        DetailedVendorLedgEntry, DetailedVendorLedgEntry2 : Record "Detailed Vendor Ledg. Entry";
    begin
        DetailedVendorLedgEntry.SetCurrentKey("Vendor Ledger Entry No.", "Entry Type");
        DetailedVendorLedgEntry.SetRange("Vendor Ledger Entry No.", EntryNo);
        DetailedVendorLedgEntry.SetRange("Entry Type", DetailedVendorLedgEntry."Entry Type"::Application);
        DetailedVendorLedgEntry.SetRange(Unapplied, false);
        if DetailedVendorLedgEntry.FindSet() then
            repeat
                if DetailedVendorLedgEntry."Applied Vend. Ledger Entry No." <> EntryNo then
                    AddEntryNo(AppliedEntryNos, DetailedVendorLedgEntry."Applied Vend. Ledger Entry No.")
                else begin
                    DetailedVendorLedgEntry2.SetCurrentKey("Applied Vend. Ledger Entry No.", "Entry Type");
                    DetailedVendorLedgEntry2.SetRange("Applied Vend. Ledger Entry No.", EntryNo);
                    DetailedVendorLedgEntry2.SetRange("Entry Type", DetailedVendorLedgEntry2."Entry Type"::Application);
                    DetailedVendorLedgEntry2.SetRange("Transaction No.", DetailedVendorLedgEntry."Transaction No.");
                    DetailedVendorLedgEntry2.SetRange(Unapplied, false);
                    DetailedVendorLedgEntry2.SetFilter("Vendor Ledger Entry No.", '<>%1', EntryNo);
                    if DetailedVendorLedgEntry2.FindSet() then
                        repeat
                            AddEntryNo(AppliedEntryNos, DetailedVendorLedgEntry2."Vendor Ledger Entry No.");
                        until DetailedVendorLedgEntry2.Next() = 0;
                end;
            until DetailedVendorLedgEntry.Next() = 0;
    end;

    local procedure AddEntryNo(var EntryNos: List of [Integer]; EntryNo: Integer)
    begin
        if not EntryNos.Contains(EntryNo) then
            EntryNos.Add(EntryNo);
    end;

    local procedure DescribeEntry(VendorLedgerEntry: Record "Vendor Ledger Entry"; LoadNo: Code[20]) Entry: JsonObject
    begin
        Entry.Add('entryNo', VendorLedgerEntry."Entry No.");
        Entry.Add('documentType', Format(VendorLedgerEntry."Document Type"));
        Entry.Add('documentNo', VendorLedgerEntry."Document No.");
        Entry.Add('sourceCode', VendorLedgerEntry."Source Code");
        Entry.Add('loadNo', LoadNo);
    end;

    // The G/L entry with the payment's own entry number always belongs to it. The document's other G/L entries are
    // shared by all its ledger entries, so they are filled only when every one of those carries the same load.
    local procedure FillGLEntries(VendorLedgerEntry: Record "Vendor Ledger Entry"; LoadNo: Code[20]; DryRun: Boolean; var Filled: JsonArray; var Left: JsonArray)
    var
        GLEntry: Record "G/L Entry";
        EntryNos: List of [Integer];
        EntryNo: Integer;
        SameLoad: Boolean;
    begin
        SameLoad := DocumentHasOnlyLoadNo(VendorLedgerEntry, LoadNo);
        GLEntry.SetCurrentKey("Transaction No.");
        GLEntry.SetRange("Transaction No.", VendorLedgerEntry."Transaction No.");
        GLEntry.SetRange("Document No.", VendorLedgerEntry."Document No.");
        if GLEntry.FindSet() then
            repeat
                if PopulateEntryLoadNos.GetGeneralLedgerEntryLoadNoValue(GLEntry) = '' then
                    if (GLEntry."BA Multi-Load No." = '') and (SameLoad or (GLEntry."Entry No." = VendorLedgerEntry."Entry No.")) then begin
                        EntryNos.Add(GLEntry."Entry No.");
                        Filled.Add(GLEntry."Entry No.");
                    end else
                        Left.Add(GLEntry."Entry No.");
            until GLEntry.Next() = 0;
        if DryRun then
            exit;
        GLEntry.ReadIsolation := IsolationLevel::UpdLock;
        foreach EntryNo in EntryNos do begin
            GLEntry.Get(EntryNo);
            if PopulateEntryLoadNos.GetGeneralLedgerEntryLoadNoValue(GLEntry) = '' then begin
                PopulateEntryLoadNos.SetGeneralLedgerEntryLoadNoValue(GLEntry, LoadNo);
                GLEntry.Modify(false);
            end;
        end;
    end;

    local procedure DocumentHasOnlyLoadNo(VendorLedgerEntry: Record "Vendor Ledger Entry"; LoadNo: Code[20]): Boolean
    var
        VendorLedgerEntry2: Record "Vendor Ledger Entry";
        CustLedgerEntry: Record "Cust. Ledger Entry";
        Applied: JsonArray;
        Outcome: Text;
        OtherLoadNo: Code[20];
    begin
        VendorLedgerEntry2.SetCurrentKey("Transaction No.");
        VendorLedgerEntry2.SetRange("Transaction No.", VendorLedgerEntry."Transaction No.");
        VendorLedgerEntry2.SetRange("Document No.", VendorLedgerEntry."Document No.");
        VendorLedgerEntry2.SetFilter("Entry No.", '<>%1', VendorLedgerEntry."Entry No.");
        if VendorLedgerEntry2.FindSet() then
            repeat
                OtherLoadNo := PopulateEntryLoadNos.GetVendorLedgerEntryLoadNoValue(VendorLedgerEntry2);
                if (OtherLoadNo = '') and (VendorLedgerEntry2."Document Type" = VendorLedgerEntry2."Document Type"::Payment) then
                    OtherLoadNo := FindPaymentLoadNo(VendorLedgerEntry2, Outcome, Applied);
                if OtherLoadNo <> LoadNo then
                    exit(false);
            until VendorLedgerEntry2.Next() = 0;

        CustLedgerEntry.SetCurrentKey("Transaction No.");
        CustLedgerEntry.SetRange("Transaction No.", VendorLedgerEntry."Transaction No.");
        CustLedgerEntry.SetRange("Document No.", VendorLedgerEntry."Document No.");
        if CustLedgerEntry.FindSet() then
            repeat
                if PopulateEntryLoadNos.GetCustLedgerEntryLoadNoValue(CustLedgerEntry) <> LoadNo then
                    exit(false);
            until CustLedgerEntry.Next() = 0;
        exit(true);
    end;

    local procedure FillVendorLedgerEntry(EntryNo: Integer; LoadNo: Code[20])
    var
        VendorLedgerEntry: Record "Vendor Ledger Entry";
    begin
        VendorLedgerEntry.ReadIsolation := IsolationLevel::UpdLock;
        VendorLedgerEntry.Get(EntryNo);
        VendorLedgerEntry.TestField("Document Type", VendorLedgerEntry."Document Type"::Payment);
        PopulateEntryLoadNos.FillBlankVendorLedgerEntryLoadNo(VendorLedgerEntry, LoadNo, VendorLedgerEntry."Document No.");
    end;

    // The list holds the loads of the applied invoices in entry number order, as codeunit "BA Subscribers" writes it.
    // A payment whose list names a load that none of its invoices has is reported and left alone.
    procedure CompleteMultiLoadNo(var PaymentLoadNoFill: Record "BA Payment Load No. Fill"): Text
    var
        VendorLedgerEntry: Record "Vendor Ledger Entry";
        GLEntry: Record "G/L Entry";
        LoadNos, DocumentNos, UnexpectedLoadNos : List of [Code[20]];
        EntryNos: List of [Integer];
        Result: JsonObject;
        GLEntries: JsonArray;
        MultiLoadNo, Outcome, ResultText : Text;
        EntryNo: Integer;
    begin
        CheckLoadNoFields();
        SourceCodeSetup.Get();
        VendorLedgerEntry.Get(PaymentLoadNoFill."Vendor Ledger Entry No.");
        VendorLedgerEntry.TestField("Document Type", VendorLedgerEntry."Document Type"::Payment);
        FindInvoiceLoadNos(VendorLedgerEntry."Entry No.", LoadNos, DocumentNos);
        MultiLoadNo := LoadNoMgt.JoinLoadNos(LoadNos);
        if StrLen(MultiLoadNo) > MaxStrLen(GLEntry."BA Multi-Load No.") then
            Error(MultiLoadNoTooLongErr, VendorLedgerEntry."Entry No.", MaxStrLen(GLEntry."BA Multi-Load No."));

        case true of
            VendorLedgerEntry.Reversed, VendorLedgerEntry."Source Code" = SourceCodeSetup.Reversal:
                Outcome := ReversedTok;
            VendorLedgerEntry."Source Code" = SourceCodeSetup."Financially Voided Check":
                Outcome := VoidTok;
            PopulateEntryLoadNos.GetVendorLedgerEntryLoadNoValue(VendorLedgerEntry) <> '':
                Outcome := HasLoadNoTok;
            LoadNos.Count() < 2:
                Outcome := NotSeveralLoadsTok;
            else begin
                FindMultiLoadGLEntries(VendorLedgerEntry, not PaymentLoadNoFill."Dry Run", EntryNos);
                Outcome := CompleteTok;
                foreach EntryNo in EntryNos do begin
                    GLEntry.Get(EntryNo);
                    GLEntries.Add(DescribeMultiLoadNo(GLEntry));
                    AddUnexpectedLoadNos(GLEntry."BA Multi-Load No.", LoadNos, DocumentNos, UnexpectedLoadNos);
                    if GLEntry."BA Multi-Load No." <> MultiLoadNo then
                        Outcome := FilledTok;
                end;
                if EntryNos.Count() = 0 then
                    Outcome := NoGLEntryTok;
                if UnexpectedLoadNos.Count() > 0 then
                    Outcome := UnexpectedLoadTok;
            end;
        end;

        if Outcome = FilledTok then
            foreach EntryNo in EntryNos do begin
                GLEntry.Get(EntryNo);
                if GLEntry."BA Multi-Load No." <> MultiLoadNo then begin
                    PaymentLoadNoFill."Filled Count" += 1;
                    if not PaymentLoadNoFill."Dry Run" then begin
                        GLEntry."BA Multi-Load No." := CopyStr(MultiLoadNo, 1, MaxStrLen(GLEntry."BA Multi-Load No."));
                        GLEntry.Modify(false);
                    end;
                end;
            end;
        PaymentLoadNoFill."Payment Count" := 1;

        Result.Add('entryNo', VendorLedgerEntry."Entry No.");
        Result.Add('documentNo', VendorLedgerEntry."Document No.");
        Result.Add('outcome', Outcome);
        Result.Add('multiLoadNo', MultiLoadNo);
        Result.Add('loadCount', LoadNos.Count());
        Result.Add('documentNosNotListed', LoadNoMgt.JoinLoadNos(DocumentNos));
        Result.Add('unexpectedLoads', LoadNoMgt.JoinLoadNos(UnexpectedLoadNos));
        Result.Add('glEntriesBefore', GLEntries);
        Result.WriteTo(ResultText);
        exit(ResultText);
    end;

    // IsDocumentNo rather than IsLoadNo: an invoice's unusual load, such as one with two suffixes, still belongs in
    // the list.
    local procedure FindInvoiceLoadNos(PaymentEntryNo: Integer; var LoadNos: List of [Code[20]]; var DocumentNos: List of [Code[20]])
    var
        VendorLedgerEntry: Record "Vendor Ledger Entry";
        TempVendorLedgerEntry: Record "Vendor Ledger Entry" temporary;
        AppliedEntryNos: List of [Integer];
        LoadNo: Code[20];
        EntryNo: Integer;
    begin
        FindAppliedEntries(PaymentEntryNo, AppliedEntryNos);
        foreach EntryNo in AppliedEntryNos do
            if VendorLedgerEntry.Get(EntryNo) then
                if VendorLedgerEntry."Document Type" = VendorLedgerEntry."Document Type"::Invoice then begin
                    TempVendorLedgerEntry := VendorLedgerEntry;
                    TempVendorLedgerEntry.Insert(false);
                end;

        if TempVendorLedgerEntry.FindSet() then
            repeat
                VendorLedgerEntry.Get(TempVendorLedgerEntry."Entry No.");
                LoadNo := PopulateEntryLoadNos.GetVendorLedgerEntryLoadNoValue(VendorLedgerEntry);
                if LoadNo <> '' then
                    if LoadNoMgt.IsDocumentNo(LoadNo, VendorLedgerEntry."Document No.", '') then
                        AddLoadNo(DocumentNos, LoadNo)
                    else
                        AddLoadNo(LoadNos, LoadNo);
            until TempVendorLedgerEntry.Next() = 0;
    end;

    // The list sits on the payment's payables entry (same entry number) and on the entry that balances it against the
    // vendor. The balancing entry counts only when the document posted no other ledger entry in the transaction,
    // because it could otherwise cover that entry's loads too.
    local procedure FindMultiLoadGLEntries(VendorLedgerEntry: Record "Vendor Ledger Entry"; LockEntries: Boolean; var EntryNos: List of [Integer])
    var
        GLEntry: Record "G/L Entry";
        OnlyLedgerEntry, IsBalancingEntry : Boolean;
    begin
        OnlyLedgerEntry := IsOnlyLedgerEntryOfDocument(VendorLedgerEntry);
        if LockEntries then
            GLEntry.ReadIsolation := IsolationLevel::UpdLock;
        GLEntry.SetCurrentKey("Transaction No.");
        GLEntry.SetRange("Transaction No.", VendorLedgerEntry."Transaction No.");
        GLEntry.SetRange("Document No.", VendorLedgerEntry."Document No.");
        GLEntry.SetRange("Posting Date", VendorLedgerEntry."Posting Date");
        if GLEntry.FindSet() then
            repeat
                IsBalancingEntry := OnlyLedgerEntry and
                    (GLEntry."Bal. Account Type" = GLEntry."Bal. Account Type"::Vendor) and
                    (GLEntry."Bal. Account No." = VendorLedgerEntry."Vendor No.");
                if IsBalancingEntry or (GLEntry."Entry No." = VendorLedgerEntry."Entry No.") then
                    if PopulateEntryLoadNos.GetGeneralLedgerEntryLoadNoValue(GLEntry) = '' then
                        EntryNos.Add(GLEntry."Entry No.");
            until GLEntry.Next() = 0;
    end;

    local procedure IsOnlyLedgerEntryOfDocument(VendorLedgerEntry: Record "Vendor Ledger Entry"): Boolean
    var
        VendorLedgerEntry2: Record "Vendor Ledger Entry";
        CustLedgerEntry: Record "Cust. Ledger Entry";
    begin
        VendorLedgerEntry2.SetCurrentKey("Transaction No.");
        VendorLedgerEntry2.SetRange("Transaction No.", VendorLedgerEntry."Transaction No.");
        VendorLedgerEntry2.SetRange("Document No.", VendorLedgerEntry."Document No.");
        VendorLedgerEntry2.SetFilter("Entry No.", '<>%1', VendorLedgerEntry."Entry No.");
        if not VendorLedgerEntry2.IsEmpty() then
            exit(false);
        CustLedgerEntry.SetCurrentKey("Transaction No.");
        CustLedgerEntry.SetRange("Transaction No.", VendorLedgerEntry."Transaction No.");
        CustLedgerEntry.SetRange("Document No.", VendorLedgerEntry."Document No.");
        exit(CustLedgerEntry.IsEmpty());
    end;

    local procedure AddUnexpectedLoadNos(MultiLoadNo: Text; var LoadNos: List of [Code[20]]; var DocumentNos: List of [Code[20]]; var UnexpectedLoadNos: List of [Code[20]])
    var
        Value: Text;
        LoadNo: Code[20];
    begin
        foreach Value in MultiLoadNo.Split(',') do begin
            LoadNo := CopyStr(Value, 1, MaxStrLen(LoadNo));
            if LoadNo <> '' then
                if not (LoadNos.Contains(LoadNo) or DocumentNos.Contains(LoadNo)) then
                    AddLoadNo(UnexpectedLoadNos, LoadNo);
        end;
    end;

    local procedure AddLoadNo(var LoadNos: List of [Code[20]]; LoadNo: Code[20])
    begin
        if not LoadNos.Contains(LoadNo) then
            LoadNos.Add(LoadNo);
    end;

    local procedure DescribeMultiLoadNo(GLEntry: Record "G/L Entry") Entry: JsonObject
    begin
        Entry.Add('entryNo', GLEntry."Entry No.");
        Entry.Add('multiLoadNo', GLEntry."BA Multi-Load No.");
    end;

    local procedure CheckLoadNoFields()
    var
        RecRef: RecordRef;
    begin
        RecRef.Open(Database::"Vendor Ledger Entry");
        if not RecRef.FieldExist(PopulateEntryLoadNos.VendorLedgerEntryLoadNoFieldNo()) then
            Error(LoadNoFieldMissingErr);
        RecRef.Close();
        RecRef.Open(Database::"G/L Entry");
        if not RecRef.FieldExist(PopulateEntryLoadNos.GeneralLedgerEntryLoadNoFieldNo()) then
            Error(LoadNoFieldMissingErr);
    end;

    local procedure MaxBatchSize(): Integer
    begin
        exit(200);
    end;

    local procedure EntryRangePerCall(): Integer
    begin
        exit(250000);
    end;
}
