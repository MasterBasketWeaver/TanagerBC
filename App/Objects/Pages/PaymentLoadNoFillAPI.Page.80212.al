page 80212 "BA Payment Load No. Fill API"
{
    PageType = API;
    APIPublisher = 'bryanaBC';
    APIGroup = 'loadno';
    APIVersion = 'v1.0';
    EntityName = 'paymentLoadNoFill';
    EntitySetName = 'paymentLoadNoFills';
    SourceTable = "BA Payment Load No. Fill";
    ODataKeyFields = "Entry No.";
    DelayedInsert = true;
    ModifyAllowed = false;
    DeleteAllowed = false;
    Extensible = false;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Records)
            {
                field(entryNo; Rec."Entry No.") { }
                field(dryRun; Rec."Dry Run") { }
                field(fromEntryNo; Rec."From Entry No.") { }
                field(batchSize; Rec."Batch Size") { }
                field(vendorLedgerEntryNo; Rec."Vendor Ledger Entry No.") { }
                field(nextEntryNo; Rec."Next Entry No.") { Editable = false; }
                field(finished; Rec.Finished) { Editable = false; }
                field(paymentCount; Rec."Payment Count") { Editable = false; }
                field(filledCount; Rec."Filled Count") { Editable = false; }
                field(results; ResultText) { Editable = false; }
            }
        }
    }

    // A POST handles one batch; repeat with fromEntryNo = nextEntryNo until finished.
    // With vendorLedgerEntryNo it instead completes the Multi-Load No. on that one payment's G/L entries.
    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    var
        FillPaymentLoadNos: Codeunit "BA Fill Payment Load Nos.";
    begin
        if Rec."Vendor Ledger Entry No." <> 0 then
            ResultText := FillPaymentLoadNos.CompleteMultiLoadNo(Rec)
        else
            ResultText := FillPaymentLoadNos.Run(Rec);
        Rec.Insert();
        exit(false);
    end;

    var
        ResultText: Text;
}
