page 80207 "BA Sales Invoice Headers API"
{
    PageType = API;
    APIPublisher = 'bryanaBC';
    APIGroup = 'loadno';
    APIVersion = 'v1.0';
    EntityName = 'postedSalesInvoice';
    EntitySetName = 'postedSalesInvoices';
    SourceTable = "Sales Invoice Header";
    ODataKeyFields = SystemId;
    DelayedInsert = true;
    InsertAllowed = false;
    DeleteAllowed = false;
    ModifyAllowed = true;
    Extensible = false;
    ApplicationArea = All;
    // Posted documents are indirect-modify only; the writes themselves go through "BA Load No. Mgt.".
    Permissions = tabledata "Sales Invoice Header" = rm,
        tabledata "Cust. Ledger Entry" = rm;

    layout
    {
        area(Content)
        {
            repeater(Records)
            {
                field(id; Rec.SystemId) { Editable = false; }
                field(no; Rec."No.") { Editable = false; }
                field(preAssignedNo; Rec."Pre-Assigned No.") { Editable = false; }
                field(sellToCustomerNo; Rec."Sell-to Customer No.") { Editable = false; }
                field(billToCustomerNo; Rec."Bill-to Customer No.") { Editable = false; }
                field(postingDate; Rec."Posting Date") { Editable = false; }
                field(externalDocumentNo; Rec."External Document No.") { Editable = false; }
                field(custLedgerEntryNo; Rec."Cust. Ledger Entry No.") { Editable = false; }
                field(postingDescription; PostingDescription)
                {
                    trigger OnValidate()
                    begin
                        LoadNoMgt.SetSalesInvoicePostingDescription(Rec."No.", PostingDescription);
                        Rec.Get(Rec."No.");
                    end;
                }
                // The invoice header has no Load No. field: this is its customer ledger entry's.
                field(entryLoadNo; EntryLoadNo)
                {
                    trigger OnValidate()
                    begin
                        Rec.TestField("Cust. Ledger Entry No.");
                        LoadNoMgt.SetCustLedgerEntryLoadNo(Rec."Cust. Ledger Entry No.", EntryLoadNo);
                    end;
                }
                field(suggestedLoadNo; SuggestedLoadNo) { Editable = false; }
                field(systemModifiedAt; Rec.SystemModifiedAt) { Editable = false; }
            }
        }
    }

    trigger OnAfterGetRecord()
    var
        CustLedgerEntry: Record "Cust. Ledger Entry";
    begin
        PostingDescription := Rec."Posting Description";
        EntryLoadNo := '';
        if CustLedgerEntry.Get(Rec."Cust. Ledger Entry No.") then
            EntryLoadNo := PopulateEntryLoadNos.GetCustLedgerEntryLoadNoValue(CustLedgerEntry);
        SuggestedLoadNo := LoadNoMgt.ResolveSalesInvoiceLoadNo(Rec);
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
