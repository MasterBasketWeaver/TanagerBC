codeunit 80208 "BA Fill Payment Load Nos."
{
    // Fills the blank Load No. of vendor payments from the invoices they are applied to. Never replaces a value.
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
