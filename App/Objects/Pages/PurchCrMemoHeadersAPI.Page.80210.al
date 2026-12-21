page 80210 "BA Purch. Cr. Memo Headers API"
{
    PageType = API;
    APIPublisher = 'bryanaBC';
    APIGroup = 'loadno';
    APIVersion = 'v1.0';
    EntityName = 'postedPurchaseCreditMemo';
    EntitySetName = 'postedPurchaseCreditMemos';
    SourceTable = "Purch. Cr. Memo Hdr.";
    ODataKeyFields = SystemId;
    DelayedInsert = true;
    InsertAllowed = false;
    DeleteAllowed = false;
    ModifyAllowed = true;
    Extensible = false;
    ApplicationArea = All;
    // Posted documents are indirect-modify only; the writes themselves go through "BA Load No. Mgt.".
    Permissions = tabledata "Purch. Cr. Memo Hdr." = rm,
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
                field(vendorCrMemoNo; Rec."Vendor Cr. Memo No.") { Editable = false; }
                field(appliesToDocNo; Rec."Applies-to Doc. No.") { Editable = false; }
                field(vendorLedgerEntryNo; Rec."Vendor Ledger Entry No.") { Editable = false; }
                field(postingDescription; PostingDescription)
                {
                    trigger OnValidate()
                    begin
                        LoadNoMgt.SetPurchCrMemoPostingDescription(Rec."No.", PostingDescription);
                        Rec.Get(Rec."No.");
                    end;
                }
                field(loadNo; LoadNo)
                {
                    trigger OnValidate()
                    begin
                        LoadNoMgt.SetPurchCrMemoLoadNo(Rec."No.", LoadNo);
                        Rec.Get(Rec."No.");
                    end;
                }
                // The credit memo's vendor ledger entry Load No.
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
        LoadNo := LoadNoMgt.GetPurchCrMemoHeaderLoadNo(Rec);
        EntryLoadNo := '';
        if VendorLedgerEntry.Get(Rec."Vendor Ledger Entry No.") then
            EntryLoadNo := PopulateEntryLoadNos.GetVendorLedgerEntryLoadNoValue(VendorLedgerEntry);
        SuggestedLoadNo := LoadNoMgt.ResolvePurchCrMemoLoadNo(Rec);
    end;

    trigger OnModifyRecord(): Boolean
    begin
        exit(false);
    end;

    var
        PopulateEntryLoadNos: Codeunit "BA Populate Entry Load Nos.";
        LoadNoMgt: Codeunit "BA Load No. Mgt.";
        PostingDescription: Text[100];
        LoadNo, EntryLoadNo, SuggestedLoadNo : Code[20];
}
