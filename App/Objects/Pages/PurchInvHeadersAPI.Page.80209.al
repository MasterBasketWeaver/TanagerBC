page 80209 "BA Purch. Inv. Headers API"
{
    PageType = API;
    APIPublisher = 'bryanaBC';
    APIGroup = 'loadno';
    APIVersion = 'v1.0';
    EntityName = 'postedPurchaseInvoice';
    EntitySetName = 'postedPurchaseInvoices';
    SourceTable = "Purch. Inv. Header";
    ODataKeyFields = SystemId;
    DelayedInsert = true;
    InsertAllowed = false;
    DeleteAllowed = false;
    ModifyAllowed = true;
    Extensible = false;
    ApplicationArea = All;
    // Posted documents are indirect-modify only; the writes themselves go through "BA Load No. Mgt.".
    Permissions = tabledata "Purch. Inv. Header" = rm,
        tabledata "Vendor Ledger Entry" = rm;

    layout
    {
        area(Content)
        {
            repeater(Records)
            {
                field(id; Rec.SystemId) { Editable = false; }
                field(no; Rec."No.") { Editable = false; }
                field(preAssignedNo; Rec."Pre-Assigned No.") { Editable = false; }
                field(buyFromVendorNo; Rec."Buy-from Vendor No.") { Editable = false; }
                field(payToVendorNo; Rec."Pay-to Vendor No.") { Editable = false; }
                field(postingDate; Rec."Posting Date") { Editable = false; }
                field(vendorInvoiceNo; Rec."Vendor Invoice No.") { Editable = false; }
                field(vendorLedgerEntryNo; Rec."Vendor Ledger Entry No.") { Editable = false; }
                field(postingDescription; PostingDescription)
                {
                    trigger OnValidate()
                    begin
                        LoadNoMgt.SetPurchInvoicePostingDescription(Rec."No.", PostingDescription);
                        Rec.Get(Rec."No.");
                    end;
                }
                // The invoice header has no Load No. field: this is its vendor ledger entry's.
                field(entryLoadNo; EntryLoadNo)
                {
                    trigger OnValidate()
                    begin
                        Rec.TestField("Vendor Ledger Entry No.");
                        LoadNoMgt.SetVendorLedgerEntryLoadNo(Rec."Vendor Ledger Entry No.", EntryLoadNo);
                    end;
                }
                field(suggestedLoadNo; SuggestedLoadNo) { Editable = false; }
                field(systemModifiedAt; Rec.SystemModifiedAt) { Editable = false; }
            }
        }
    }

    trigger OnAfterGetRecord()
    var
        VendorLedgerEntry: Record "Vendor Ledger Entry";
    begin
        PostingDescription := Rec."Posting Description";
        EntryLoadNo := '';
        if VendorLedgerEntry.Get(Rec."Vendor Ledger Entry No.") then
            EntryLoadNo := PopulateEntryLoadNos.GetVendorLedgerEntryLoadNoValue(VendorLedgerEntry);
        SuggestedLoadNo := LoadNoMgt.ResolvePurchInvoiceLoadNo(Rec);
    end;

    trigger OnModifyRecord(): Boolean
    begin
        exit(false);
    end;

    var
        PopulateEntryLoadNos: Codeunit "BA Populate Entry Load Nos.";
        LoadNoMgt: Codeunit "BA Load No. Mgt.";
        PostingDescription: Text[100];
        EntryLoadNo, SuggestedLoadNo : Code[20];
}
