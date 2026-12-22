codeunit 80209 "BA Rebuild Multi-Load Nos."
{
    // Rebuilds the lists of one document that start with a comma, a sign that an older JoinLoadNos dropped the first
    // load. The list is the one codeunit "BA Subscribers" writes when entries are applied: the loads of the applying
    // entry and of everything applied to it. With fewer than two loads the field stays blank, as that code leaves it.
    // Whatever this does not settle is reported and left as it is.
    Permissions = tabledata "G/L Entry" = rm,
        tabledata "Detailed Vendor Ledg. Entry" = r,
        tabledata "Detailed Cust. Ledg. Entry" = r,
        tabledata "Vendor Ledger Entry" = r,
        tabledata "Cust. Ledger Entry" = r;

    var
        PopulateEntryLoadNos: Codeunit "BA Populate Entry Load Nos.";
        LoadNoMgt: Codeunit "BA Load No. Mgt.";
        LoadNosByApplyingEntry, DocumentNosByApplyingEntry, PartAppliedByApplyingEntry : Dictionary of [Integer, List of [Code[20]]];
        EntryCountByApplyingEntry: Dictionary of [Integer, Integer];
        IsCustomer: Boolean;
        DocumentNoPrefixesTok: Label 'VCH,INV,PCM,CM,PMT,PSI-,PPI-,RB-,DEP,JE', Locked = true;
        RebuiltTok: Label 'Rebuilt', Locked = true;
        AmbiguousTok: Label 'Ambiguous', Locked = true;
        HasLoadNoTok: Label 'HasLoadNo', Locked = true;
        ReversedTok: Label 'Reversed', Locked = true;
        NoAppliedEntriesTok: Label 'NoAppliedEntries', Locked = true;
        ClearedTok: Label 'Cleared', Locked = true;
        UnexpectedLoadTok: Label 'UnexpectedLoad', Locked = true;
        PartAppliedLoadTok: Label 'PartAppliedLoad', Locked = true;
        UnusualValueTok: Label 'UnusualValue', Locked = true;
        TooLongTok: Label 'TooLong', Locked = true;
        RestoredTok: Label 'Restored', Locked = true;
        ListChangedErr: Label 'The Multi-Load No. of G/L entry %1 is not the expected value.', Comment = '%1 = Entry number';
        NotPreviousListErr: Label 'The previous list must start with a comma.';


    // Cost per call: the G/L entries of one transaction, and one indexed read per application of its ledger entries.
    procedure Run(var PaymentLoadNoFill: Record "BA Payment Load No. Fill"): Text
    var
        GLEntry: Record "G/L Entry";
        NewLists: Dictionary of [Integer, Text];
        Results: JsonArray;
        NewList, ResultText : Text;
        EntryNo: Integer;
    begin
        PaymentLoadNoFill.TestField("Transaction No.");
        PaymentLoadNoFill.TestField("Document No.");
        if not PaymentLoadNoFill."Dry Run" then
            GLEntry.ReadIsolation := IsolationLevel::UpdLock;
        GLEntry.SetCurrentKey("Transaction No.");
        GLEntry.SetRange("Transaction No.", PaymentLoadNoFill."Transaction No.");
        GLEntry.SetRange("Document No.", PaymentLoadNoFill."Document No.");
        GLEntry.SetFilter("BA Multi-Load No.", ',*');
        if GLEntry.FindSet() then
            repeat
                PaymentLoadNoFill."Payment Count" += 1;
                Results.Add(ExamineGLEntry(GLEntry, NewLists));
            until GLEntry.Next() = 0;

        PaymentLoadNoFill."Filled Count" := NewLists.Count();
        if not PaymentLoadNoFill."Dry Run" then
            foreach EntryNo in NewLists.Keys() do begin
                NewList := NewLists.Get(EntryNo);
                GLEntry.Get(EntryNo);
                GLEntry."BA Multi-Load No." := CopyStr(NewList, 1, MaxStrLen(GLEntry."BA Multi-Load No."));
                GLEntry.Modify(false);
            end;
        Results.WriteTo(ResultText);
        exit(ResultText);
    end;

    // Puts back a list that Run replaced. Only a list starting with a comma can have been replaced, and the caller
    // states the current value, so this can't overwrite a later change.
    procedure Restore(var PaymentLoadNoFill: Record "BA Payment Load No. Fill"): Text
    var
        GLEntry: Record "G/L Entry";
        Result: JsonObject;
        ResultText: Text;
    begin
        if CopyStr(PaymentLoadNoFill."Previous List", 1, 1) <> ',' then
            Error(NotPreviousListErr);
        GLEntry.ReadIsolation := IsolationLevel::UpdLock;
        GLEntry.Get(PaymentLoadNoFill."G/L Entry No.");
        GLEntry.TestField("Transaction No.", PaymentLoadNoFill."Transaction No.");
        GLEntry.TestField("Document No.", PaymentLoadNoFill."Document No.");
        if GLEntry."BA Multi-Load No." <> PaymentLoadNoFill."Expected List" then
            Error(ListChangedErr, GLEntry."Entry No.");
        PaymentLoadNoFill."Filled Count" := 1;
        if not PaymentLoadNoFill."Dry Run" then begin
            GLEntry."BA Multi-Load No." := PaymentLoadNoFill."Previous List";
            GLEntry.Modify(false);
        end;
        Result.Add('entryNo', GLEntry."Entry No.");
        Result.Add('outcome', RestoredTok);
        Result.WriteTo(ResultText);
        exit(ResultText);
    end;

    local procedure ExamineGLEntry(GLEntry: Record "G/L Entry"; var NewLists: Dictionary of [Integer, Text]) Result: JsonObject
    var
        LoadNos, DocumentNos, UnexpectedLoadNos, PartAppliedLoadNos : List of [Code[20]];
        LedgerEntryNos: List of [Integer];
        Outcome, NewList : Text;
    begin
        FindLedgerEntries(GLEntry, LedgerEntryNos);
        Outcome := FindLoadNos(GLEntry, LedgerEntryNos, LoadNos, DocumentNos, PartAppliedLoadNos);
        NewList := LoadNoMgt.JoinLoadNos(LoadNos);
        if Outcome = '' then begin
            FindUnexpectedLoadNos(GLEntry."BA Multi-Load No.", LoadNos, DocumentNos, UnexpectedLoadNos);
            case true of
                (LoadNos.Count() < 2) and not HasRealLoad(UnexpectedLoadNos):
                    begin
                        Outcome := ClearedTok;
                        NewLists.Add(GLEntry."Entry No.", '');
                    end;
                LoadNos.Count() < 2:
                    Outcome := UnexpectedLoadTok;
                HasUnusualValue(LoadNos):
                    Outcome := UnusualValueTok;
                UnexpectedLoadNos.Count() > 0:
                    Outcome := UnexpectedLoadTok;
                PartAppliedLoadNos.Count() > 0:
                    Outcome := PartAppliedLoadTok;
                StrLen(NewList) > MaxStrLen(GLEntry."BA Multi-Load No."):
                    Outcome := TooLongTok;
                else begin
                    Outcome := RebuiltTok;
                    NewLists.Add(GLEntry."Entry No.", NewList);
                end;
            end;
        end;

        Result.Add('entryNo', GLEntry."Entry No.");
        Result.Add('ledger', LedgerName());
        Result.Add('ledgerEntryNo', FirstOrZero(LedgerEntryNos));
        Result.Add('ledgerEntryCount', LedgerEntryNos.Count());
        Result.Add('outcome', Outcome);
        Result.Add('before', GLEntry."BA Multi-Load No.");
        Result.Add('list', NewList);
        Result.Add('documentNosNotListed', LoadNoMgt.JoinLoadNos(DocumentNos));
        Result.Add('unexpectedLoads', LoadNoMgt.JoinLoadNos(UnexpectedLoadNos));
        Result.Add('partAppliedLoads', LoadNoMgt.JoinLoadNos(PartAppliedLoadNos));
    end;

    // A receivables or payables G/L entry has its ledger entry's number. Any other G/L entry names only the account it
    // balances, so all the document's ledger entries of that account are candidates.
    local procedure FindLedgerEntries(GLEntry: Record "G/L Entry"; var LedgerEntryNos: List of [Integer])
    var
        VendorLedgerEntry: Record "Vendor Ledger Entry";
        CustLedgerEntry: Record "Cust. Ledger Entry";
        AccountNo: Code[20];
        HasOwnLedgerEntry: Boolean;
    begin
        HasOwnLedgerEntry := GLEntry."Source Type" in [GLEntry."Source Type"::Customer, GLEntry."Source Type"::Vendor];
        if HasOwnLedgerEntry then begin
            IsCustomer := GLEntry."Source Type" = GLEntry."Source Type"::Customer;
            AccountNo := GLEntry."Source No.";
        end else begin
            if not (GLEntry."Bal. Account Type" in [GLEntry."Bal. Account Type"::Customer, GLEntry."Bal. Account Type"::Vendor]) then
                exit;
            IsCustomer := GLEntry."Bal. Account Type" = GLEntry."Bal. Account Type"::Customer;
            AccountNo := GLEntry."Bal. Account No.";
        end;

        if IsCustomer then begin
            CustLedgerEntry.SetCurrentKey("Transaction No.");
            CustLedgerEntry.SetRange("Transaction No.", GLEntry."Transaction No.");
            CustLedgerEntry.SetRange("Document No.", GLEntry."Document No.");
            CustLedgerEntry.SetRange("Customer No.", AccountNo);
            if HasOwnLedgerEntry then
                CustLedgerEntry.SetRange("Entry No.", GLEntry."Entry No.");
            if CustLedgerEntry.IsEmpty() then
                CustLedgerEntry.SetRange("Entry No.");
            if CustLedgerEntry.FindSet() then
                repeat
                    LedgerEntryNos.Add(CustLedgerEntry."Entry No.");
                until CustLedgerEntry.Next() = 0;
            exit;
        end;
        VendorLedgerEntry.SetCurrentKey("Transaction No.");
        VendorLedgerEntry.SetRange("Transaction No.", GLEntry."Transaction No.");
        VendorLedgerEntry.SetRange("Document No.", GLEntry."Document No.");
        VendorLedgerEntry.SetRange("Vendor No.", AccountNo);
        if HasOwnLedgerEntry then
            VendorLedgerEntry.SetRange("Entry No.", GLEntry."Entry No.");
        if VendorLedgerEntry.IsEmpty() then
            VendorLedgerEntry.SetRange("Entry No.");
        if VendorLedgerEntry.FindSet() then
            repeat
                LedgerEntryNos.Add(VendorLedgerEntry."Entry No.");
            until VendorLedgerEntry.Next() = 0;
    end;

    // Several candidates, or several applications of one entry, are fine as long as they all give the same list.
    local procedure FindLoadNos(GLEntry: Record "G/L Entry"; LedgerEntryNos: List of [Integer]; var LoadNos: List of [Code[20]]; var DocumentNos: List of [Code[20]]; var PartAppliedLoadNos: List of [Code[20]]): Text
    var
        LoadNo: Code[20];
        ApplyingEntryNos: List of [Integer];
        LedgerEntryNo, ApplyingEntryNo, WithLoadNo, WithoutApplication : Integer;
        IsReversed, HasLoadNo, HasEntries, Differs : Boolean;
    begin
        if PopulateEntryLoadNos.GetGeneralLedgerEntryLoadNoValue(GLEntry) <> '' then
            exit(HasLoadNoTok);
        if LedgerEntryNos.Count() = 0 then
            exit(AmbiguousTok);

        foreach LedgerEntryNo in LedgerEntryNos do begin
            ReadLedgerEntry(LedgerEntryNo, HasLoadNo, IsReversed);
            if IsReversed then
                exit(ReversedTok);
            if HasLoadNo then
                WithLoadNo += 1
            else
                if not AddApplyingEntryNos(LedgerEntryNo, ApplyingEntryNos) then
                    WithoutApplication += 1;
        end;
        if WithLoadNo = LedgerEntryNos.Count() then
            exit(HasLoadNoTok);
        if WithoutApplication = LedgerEntryNos.Count() then
            exit(NoAppliedEntriesTok);
        if WithLoadNo + WithoutApplication > 0 then
            exit(AmbiguousTok);

        foreach ApplyingEntryNo in ApplyingEntryNos do begin
            CollectLoadNos(ApplyingEntryNo);
            foreach LoadNo in PartAppliedByApplyingEntry.Get(ApplyingEntryNo) do
                if not PartAppliedLoadNos.Contains(LoadNo) then
                    PartAppliedLoadNos.Add(LoadNo);
            if EntryCountByApplyingEntry.Get(ApplyingEntryNo) > 1 then
                HasEntries := true;
            if ApplyingEntryNo = ApplyingEntryNos.Get(1) then begin
                LoadNos := LoadNosByApplyingEntry.Get(ApplyingEntryNo);
                DocumentNos := DocumentNosByApplyingEntry.Get(ApplyingEntryNo);
            end else
                if LoadNoMgt.JoinLoadNos(LoadNos) <> JoinedLoadNos(ApplyingEntryNo) then
                    Differs := true;
        end;
        if Differs then
            exit(AmbiguousTok);
        if not HasEntries then
            exit(NoAppliedEntriesTok);
        exit('');
    end;

    local procedure ReadLedgerEntry(LedgerEntryNo: Integer; var HasLoadNo: Boolean; var IsReversed: Boolean)
    var
        VendorLedgerEntry: Record "Vendor Ledger Entry";
        CustLedgerEntry: Record "Cust. Ledger Entry";
    begin
        if IsCustomer then begin
            CustLedgerEntry.Get(LedgerEntryNo);
            HasLoadNo := PopulateEntryLoadNos.GetCustLedgerEntryLoadNoValue(CustLedgerEntry) <> '';
            IsReversed := CustLedgerEntry.Reversed;
            exit;
        end;
        VendorLedgerEntry.Get(LedgerEntryNo);
        HasLoadNo := PopulateEntryLoadNos.GetVendorLedgerEntryLoadNoValue(VendorLedgerEntry) <> '';
        IsReversed := VendorLedgerEntry.Reversed;
    end;

    // The applying entry is the one the application was posted from. Entries it closes point to it.
    local procedure AddApplyingEntryNos(LedgerEntryNo: Integer; var ApplyingEntryNos: List of [Integer]) Found: Boolean
    var
        DetailedVendorLedgEntry: Record "Detailed Vendor Ledg. Entry";
        DetailedCustLedgEntry: Record "Detailed Cust. Ledg. Entry";
    begin
        if IsCustomer then begin
            DetailedCustLedgEntry.SetCurrentKey("Cust. Ledger Entry No.", "Entry Type");
            DetailedCustLedgEntry.SetRange("Cust. Ledger Entry No.", LedgerEntryNo);
            DetailedCustLedgEntry.SetRange("Entry Type", DetailedCustLedgEntry."Entry Type"::Application);
            DetailedCustLedgEntry.SetRange(Unapplied, false);
            if DetailedCustLedgEntry.FindSet() then
                repeat
                    Found := true;
                    AddEntryNo(ApplyingEntryNos, DetailedCustLedgEntry."Applied Cust. Ledger Entry No.");
                until DetailedCustLedgEntry.Next() = 0;
            exit;
        end;
        DetailedVendorLedgEntry.SetCurrentKey("Vendor Ledger Entry No.", "Entry Type");
        DetailedVendorLedgEntry.SetRange("Vendor Ledger Entry No.", LedgerEntryNo);
        DetailedVendorLedgEntry.SetRange("Entry Type", DetailedVendorLedgEntry."Entry Type"::Application);
        DetailedVendorLedgEntry.SetRange(Unapplied, false);
        if DetailedVendorLedgEntry.FindSet() then
            repeat
                Found := true;
                AddEntryNo(ApplyingEntryNos, DetailedVendorLedgEntry."Applied Vend. Ledger Entry No.");
            until DetailedVendorLedgEntry.Next() = 0;
    end;

    local procedure AddEntryNo(var EntryNos: List of [Integer]; EntryNo: Integer)
    begin
        if not EntryNos.Contains(EntryNo) then
            EntryNos.Add(EntryNo);
    end;

    // A batch shares one applying entry among many payments, so its loads are read once per call. Ledger entry numbers
    // are unique across customers and vendors (both come from G/L Entry), so the number alone is the key.
    // An invoice that another entry closed was only part paid here: its load is listed apart, for the user to decide.
    local procedure CollectLoadNos(ApplyingEntryNo: Integer)
    var
        VendorLedgerEntry: Record "Vendor Ledger Entry";
        TempVendorLedgerEntry: Record "Vendor Ledger Entry" temporary;
        CustLedgerEntry: Record "Cust. Ledger Entry";
        TempCustLedgerEntry: Record "Cust. Ledger Entry" temporary;
        VendEntryApplyPostedEntries: Codeunit "VendEntry-Apply Posted Entries";
        CustEntryApplyPostedEntries: Codeunit "CustEntry-Apply Posted Entries";
        LoadNos, DocumentNos, ClosedHereLoadNos, PartAppliedLoadNos : List of [Code[20]];
        LoadNo: Code[20];
        EntryCount, ApplyingClosedByEntryNo : Integer;
    begin
        if LoadNosByApplyingEntry.ContainsKey(ApplyingEntryNo) then
            exit;
        if IsCustomer then begin
            CustEntryApplyPostedEntries.GetAppliedCustLedgerEntries(TempCustLedgerEntry, ApplyingEntryNo);
            if CustLedgerEntry.Get(ApplyingEntryNo) then begin
                ApplyingClosedByEntryNo := CustLedgerEntry."Closed by Entry No.";
                TempCustLedgerEntry := CustLedgerEntry;
                if TempCustLedgerEntry.Insert(false) then;
            end;
            TempCustLedgerEntry.Reset();
            if TempCustLedgerEntry.FindSet() then
                repeat
                    EntryCount += 1;
                    CustLedgerEntry.Get(TempCustLedgerEntry."Entry No.");
                    AddLoadNo(PopulateEntryLoadNos.GetCustLedgerEntryLoadNoValue(CustLedgerEntry), CustLedgerEntry."Document No.", LoadNos, DocumentNos);
                    if (CustLedgerEntry."Closed by Entry No." = ApplyingEntryNo) or (CustLedgerEntry."Entry No." in [ApplyingEntryNo, ApplyingClosedByEntryNo]) then
                        ClosedHereLoadNos.Add(PopulateEntryLoadNos.GetCustLedgerEntryLoadNoValue(CustLedgerEntry));
                until TempCustLedgerEntry.Next() = 0;
        end else begin
            VendEntryApplyPostedEntries.GetAppliedVendLedgerEntries(TempVendorLedgerEntry, ApplyingEntryNo);
            if VendorLedgerEntry.Get(ApplyingEntryNo) then begin
                ApplyingClosedByEntryNo := VendorLedgerEntry."Closed by Entry No.";
                TempVendorLedgerEntry := VendorLedgerEntry;
                if TempVendorLedgerEntry.Insert(false) then;
            end;
            TempVendorLedgerEntry.Reset();
            if TempVendorLedgerEntry.FindSet() then
                repeat
                    EntryCount += 1;
                    VendorLedgerEntry.Get(TempVendorLedgerEntry."Entry No.");
                    AddLoadNo(PopulateEntryLoadNos.GetVendorLedgerEntryLoadNoValue(VendorLedgerEntry), VendorLedgerEntry."Document No.", LoadNos, DocumentNos);
                    if (VendorLedgerEntry."Closed by Entry No." = ApplyingEntryNo) or (VendorLedgerEntry."Entry No." in [ApplyingEntryNo, ApplyingClosedByEntryNo]) then
                        ClosedHereLoadNos.Add(PopulateEntryLoadNos.GetVendorLedgerEntryLoadNoValue(VendorLedgerEntry));
                until TempVendorLedgerEntry.Next() = 0;
        end;
        foreach LoadNo in LoadNos do
            if not ClosedHereLoadNos.Contains(LoadNo) then
                PartAppliedLoadNos.Add(LoadNo);
        PartAppliedByApplyingEntry.Add(ApplyingEntryNo, PartAppliedLoadNos);
        LoadNosByApplyingEntry.Add(ApplyingEntryNo, LoadNos);
        DocumentNosByApplyingEntry.Add(ApplyingEntryNo, DocumentNos);
        EntryCountByApplyingEntry.Add(ApplyingEntryNo, EntryCount);
    end;

    local procedure AddLoadNo(LoadNo: Code[20]; DocumentNo: Code[20]; var LoadNos: List of [Code[20]]; var DocumentNos: List of [Code[20]])
    begin
        if LoadNo = '' then
            exit;
        if IsDocumentNo(LoadNo, DocumentNo) then begin
            if not DocumentNos.Contains(LoadNo) then
                DocumentNos.Add(LoadNo);
        end else
            if not LoadNos.Contains(LoadNo) then
                LoadNos.Add(LoadNo);
    end;

    local procedure JoinedLoadNos(ApplyingEntryNo: Integer): Text
    var
        LoadNos: List of [Code[20]];
    begin
        LoadNos := LoadNosByApplyingEntry.Get(ApplyingEntryNo);
        exit(LoadNoMgt.JoinLoadNos(LoadNos));
    end;

    local procedure FindUnexpectedLoadNos(MultiLoadNo: Text; LoadNos: List of [Code[20]]; DocumentNos: List of [Code[20]]; var UnexpectedLoadNos: List of [Code[20]])
    var
        Value: Text;
        LoadNo: Code[20];
    begin
        foreach Value in MultiLoadNo.Split(',') do begin
            LoadNo := CopyStr(Value, 1, MaxStrLen(LoadNo));
            if LoadNo <> '' then
                if not (LoadNos.Contains(LoadNo) or DocumentNos.Contains(LoadNo) or UnexpectedLoadNos.Contains(LoadNo)) then
                    UnexpectedLoadNos.Add(LoadNo);
        end;
    end;

    // Some customer invoices are numbered by their load (AL-1004950), so a load-shaped value is a load even when it
    // equals the entry's own Document No. The posting code's IsDocumentNo doesn't make that exception.
    local procedure IsDocumentNo(Value: Code[20]; DocumentNo: Code[20]): Boolean
    var
        Prefixes, Prefix : Text;
    begin
        if LoadNoMgt.IsLoadNo(Value, '') then
            exit(false);
        if LoadNoMgt.IsDocumentNo(Value, DocumentNo, '') then
            exit(true);
        Prefixes := DocumentNoPrefixesTok;
        foreach Prefix in Prefixes.Split(',') do
            if CopyStr(Value, 1, StrLen(Prefix)) = Prefix then
                if CopyStr(Value, StrLen(Prefix) + 1, 1) in ['0' .. '9'] then
                    exit(true);
        exit(false);
    end;

    // Anything that isn't a document number counts, so an odd value is kept for the user rather than cleared.
    local procedure HasRealLoad(Values: List of [Code[20]]): Boolean
    var
        Value: Code[20];
    begin
        foreach Value in Values do
            if not IsDocumentNo(Value, '') then
                exit(true);
        exit(false);
    end;

    local procedure HasUnusualValue(LoadNos: List of [Code[20]]): Boolean
    var
        Value, LoadNo : Code[20];
    begin
        foreach Value in LoadNos do
            if not LoadNoMgt.FindStandaloneLoadNo(Value, LoadNo) then
                exit(true);
        exit(false);
    end;

    local procedure LedgerName(): Text
    begin
        if IsCustomer then
            exit('Customer');
        exit('Vendor');
    end;

    local procedure FirstOrZero(EntryNos: List of [Integer]): Integer
    begin
        if EntryNos.Count() = 0 then
            exit(0);
        exit(EntryNos.Get(1));
    end;
}
