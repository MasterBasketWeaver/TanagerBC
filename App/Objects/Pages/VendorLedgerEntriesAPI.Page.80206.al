page 80206 "BA Vendor Ledger Entries API"
{
    PageType = API;
    APIPublisher = 'bryanaBC';
    APIGroup = 'loadno';
    APIVersion = 'v1.0';
    EntityName = 'vendorLedgerEntry';
    EntitySetName = 'vendorLedgerEntries';
    SourceTable = "Vendor Ledger Entry";
    ODataKeyFields = SystemId;
    DelayedInsert = true;
    InsertAllowed = false;
    DeleteAllowed = false;
    ModifyAllowed = true;
    Extensible = false;
    ApplicationArea = All;
    // Ledger entries are indirect-modify only; the writes themselves go through "BA Load No. Mgt.".
    Permissions = tabledata "Vendor Ledger Entry" = rm;

    layout
    {
        area(Content)
        {
            repeater(Records)
            {
                field(id; Rec.SystemId) { Editable = false; }
                field(entryNo; Rec."Entry No.") { Editable = false; }
                field(vendorNo; Rec."Vendor No.") { Editable = false; }
                field(postingDate; Rec."Posting Date") { Editable = false; }
                field(documentType; Rec."Document Type") { Editable = false; }
                field(documentNo; Rec."Document No.") { Editable = false; }
                field(externalDocumentNo; Rec."External Document No.") { Editable = false; }
                field(open; Rec.Open) { Editable = false; }
                field(closedByEntryNo; Rec."Closed by Entry No.") { Editable = false; }
                field(description; Description)
                {
                    trigger OnValidate()
                    begin
                        LoadNoMgt.SetVendorLedgerEntryDescription(Rec."Entry No.", Description);
                        Rec.Get(Rec."Entry No.");
                    end;
                }
                field(loadNo; LoadNo)
                {
                    trigger OnValidate()
                    begin
                        LoadNoMgt.SetVendorLedgerEntryLoadNo(Rec."Entry No.", LoadNo);
                        Rec.Get(Rec."Entry No.");
                    end;
                }
                field(systemModifiedAt; Rec.SystemModifiedAt) { Editable = false; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Description := Rec.Description;
        LoadNo := PopulateEntryLoadNos.GetVendorLedgerEntryLoadNoValue(Rec);
    end;

    trigger OnModifyRecord(): Boolean
    begin
        exit(false);
    end;

    var
        PopulateEntryLoadNos: Codeunit "BA Populate Entry Load Nos.";
        LoadNoMgt: Codeunit "BA Load No. Mgt.";
        Description: Text[100];
        LoadNo: Code[20];
}
