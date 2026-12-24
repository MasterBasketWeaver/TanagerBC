codeunit 80206 "BA Load No. Mgt."
{
    // Ledger entries and posted documents are indirect-modify only under the SaaS license.
    Permissions = tabledata "Cust. Ledger Entry" = rm,
        tabledata "Vendor Ledger Entry" = rm,
        tabledata "Sales Invoice Header" = rm,
        tabledata "Sales Cr.Memo Header" = rm,
        tabledata "Purch. Inv. Header" = rm,
        tabledata "Purch. Cr. Memo Hdr." = rm,
        tabledata "Sales Invoice Line" = r,
        tabledata "Sales Cr.Memo Line" = r,
        tabledata "Purch. Inv. Line" = r,
        tabledata "Purch. Cr. Memo Line" = r;

    var
        PopulateEntryLoadNos: Codeunit "BA Populate Entry Load Nos.";
        // Pre-Assigned Nos. with these prefixes are draft or posted document numbers, not loads.
        DocumentNoPrefixesTok: Label 'INV,PSI-,PPI-,PCM,VCH,CM', Locked = true;
        LoadKeywordsTok: Label 'load,ld,trip', Locked = true;
        LoadNoWordTok: Label 'no', Locked = true;
        // Write-off and reversal credit memos are numbered <load>-WO and <load>-R.
        LoadNoSuffixesTok: Label 'WO,R', Locked = true;
        LoadNoPrefixesTok: Label 'AL-,DDT-,TL-', Locked = true;
        LoadNoSeparatorsTok: Label ' #:/.=-', Locked = true;


    procedure ResolveSalesInvoiceLoadNo(SalesInvoiceHeader: Record "Sales Invoice Header"): Code[20]
    var
        SeveralLoads: Boolean;
    begin
        exit(ResolveSalesInvoiceLoadNo(SalesInvoiceHeader, SeveralLoads));
    end;

    procedure ResolveSalesInvoiceLoadNo(SalesInvoiceHeader: Record "Sales Invoice Header"; var SeveralLoads: Boolean): Code[20]
    var
        SalesInvoiceLine: Record "Sales Invoice Line";
        LineTexts: List of [Text];
    begin
        SeveralLoads := false;
        if not IsDocumentNo(SalesInvoiceHeader."Pre-Assigned No.", SalesInvoiceHeader."No.", SalesInvoiceHeader."Pre-Assigned No. Series") then
            exit(StripLoadNoSuffix(SalesInvoiceHeader."Pre-Assigned No."));
        SalesInvoiceLine.SetRange("Document No.", SalesInvoiceHeader."No.");
        SalesInvoiceLine.SetLoadFields(Description, "Description 2");
        if SalesInvoiceLine.FindSet() then
            repeat
                LineTexts.Add(SalesInvoiceLine.Description);
                LineTexts.Add(SalesInvoiceLine."Description 2");
            until SalesInvoiceLine.Next() = 0;
        exit(ResolveFromTexts(SalesInvoiceHeader."Pre-Assigned No.", LineTexts, FindSalesExternalLoadNo(SalesInvoiceHeader."External Document No."), SeveralLoads));
    end;

    procedure ResolveSalesCrMemoLoadNo(SalesCrMemoHeader: Record "Sales Cr.Memo Header"): Code[20]
    var
        SeveralLoads: Boolean;
    begin
        exit(ResolveSalesCrMemoLoadNo(SalesCrMemoHeader, SeveralLoads));
    end;

    procedure ResolveSalesCrMemoLoadNo(SalesCrMemoHeader: Record "Sales Cr.Memo Header"; var SeveralLoads: Boolean): Code[20]
    var
        SalesCrMemoLine: Record "Sales Cr.Memo Line";
        LineTexts: List of [Text];
        Candidate: Code[20];
    begin
        SeveralLoads := false;
        Candidate := GetSalesCrMemoHeaderLoadNo(SalesCrMemoHeader);
        if Candidate = '' then
            Candidate := SalesCrMemoHeader."Pre-Assigned No.";
        if not IsDocumentNo(Candidate, SalesCrMemoHeader."No.", SalesCrMemoHeader."Pre-Assigned No. Series") then
            exit(StripLoadNoSuffix(Candidate));
        SalesCrMemoLine.SetRange("Document No.", SalesCrMemoHeader."No.");
        SalesCrMemoLine.SetLoadFields(Description, "Description 2");
        if SalesCrMemoLine.FindSet() then
            repeat
                LineTexts.Add(SalesCrMemoLine.Description);
                LineTexts.Add(SalesCrMemoLine."Description 2");
            until SalesCrMemoLine.Next() = 0;
        exit(ResolveFromTexts(Candidate, LineTexts, FindSalesExternalLoadNo(SalesCrMemoHeader."External Document No."), SeveralLoads));
    end;

    procedure ResolvePurchInvoiceLoadNo(PurchInvHeader: Record "Purch. Inv. Header"): Code[20]
    var
        SeveralLoads: Boolean;
    begin
        exit(ResolvePurchInvoiceLoadNo(PurchInvHeader, SeveralLoads));
    end;

    procedure ResolvePurchInvoiceLoadNo(PurchInvHeader: Record "Purch. Inv. Header"; var SeveralLoads: Boolean): Code[20]
    var
        PurchInvLine: Record "Purch. Inv. Line";
        LineTexts: List of [Text];
    begin
        SeveralLoads := false;
        if not IsDocumentNo(PurchInvHeader."Pre-Assigned No.", PurchInvHeader."No.", PurchInvHeader."Pre-Assigned No. Series") then
            exit(StripLoadNoSuffix(PurchInvHeader."Pre-Assigned No."));
        PurchInvLine.SetRange("Document No.", PurchInvHeader."No.");
        PurchInvLine.SetLoadFields(Description, "Description 2");
        if PurchInvLine.FindSet() then
            repeat
                LineTexts.Add(PurchInvLine.Description);
                LineTexts.Add(PurchInvLine."Description 2");
            until PurchInvLine.Next() = 0;
        exit(ResolveFromTexts(PurchInvHeader."Pre-Assigned No.", LineTexts, FindPurchInvoiceExternalLoadNo(PurchInvHeader."Vendor Invoice No."), SeveralLoads));
    end;

    procedure ResolvePurchCrMemoLoadNo(PurchCrMemoHdr: Record "Purch. Cr. Memo Hdr."): Code[20]
    var
        SeveralLoads: Boolean;
    begin
        exit(ResolvePurchCrMemoLoadNo(PurchCrMemoHdr, SeveralLoads));
    end;

    procedure ResolvePurchCrMemoLoadNo(PurchCrMemoHdr: Record "Purch. Cr. Memo Hdr."; var SeveralLoads: Boolean): Code[20]
    var
        PurchCrMemoLine: Record "Purch. Cr. Memo Line";
        LineTexts: List of [Text];
        Candidate: Code[20];
    begin
        SeveralLoads := false;
        Candidate := GetPurchCrMemoHeaderLoadNo(PurchCrMemoHdr);
        if Candidate = '' then
            Candidate := PurchCrMemoHdr."Pre-Assigned No.";
        if not IsDocumentNo(Candidate, PurchCrMemoHdr."No.", PurchCrMemoHdr."Pre-Assigned No. Series") then
            exit(StripLoadNoSuffix(Candidate));
        PurchCrMemoLine.SetRange("Document No.", PurchCrMemoHdr."No.");
        PurchCrMemoLine.SetLoadFields(Description, "Description 2");
        if PurchCrMemoLine.FindSet() then
            repeat
                LineTexts.Add(PurchCrMemoLine.Description);
                LineTexts.Add(PurchCrMemoLine."Description 2");
            until PurchCrMemoLine.Next() = 0;
        exit(ResolveFromTexts(Candidate, LineTexts, FindPurchCrMemoExternalLoadNo(PurchCrMemoHdr."Vendor Cr. Memo No."), SeveralLoads));
    end;


    procedure IsDocumentNo(Value: Code[20]; DocumentNo: Code[20]; NoSeriesCode: Code[20]): Boolean
    var
        Prefix: Text;
    begin
        if (Value = '') or (Value = DocumentNo) then
            exit(true);
        Prefix := LeadingNonDigits(Value);
        if Prefix = '' then
            exit(false);
        if not IsDigits(CopyStr(Value, StrLen(Prefix) + 1)) then
            exit(false);
        if DocumentNoPrefixes().Contains(Prefix) then
            exit(true);
        if Prefix = LeadingNonDigits(DocumentNo) then
            exit(true);
        exit((NoSeriesCode <> '') and (Prefix = NoSeriesPrefix(NoSeriesCode)));
    end;

    procedure IsStampedDocumentNo(Value: Code[20]; DocumentNo: Code[20]; PreAssignedNo: Code[20]): Boolean
    begin
        if (Value = '') or IsLoadNo(Value, '') then
            exit(false);
        exit((Value = PreAssignedNo) or IsDocumentNo(Value, DocumentNo, ''));
    end;

    procedure JoinLoadNos(var LoadNos: List of [Code[20]]): Text
    var
        MultiLoadNo: Text;
        LoadNo: Code[20];
    begin
        if LoadNos.Count() = 0 then
            exit('');
        foreach LoadNo in LoadNos do
            if MultiLoadNo = '' then
                MultiLoadNo := LoadNo
            else
                MultiLoadNo := StrSubstNo('%1,%2', MultiLoadNo, LoadNo);
        exit(MultiLoadNo);
    end;

    procedure StripLoadNoSuffix(Value: Code[20]): Code[20]
    var
        Base, Suffix : Text;
        DashPosition: Integer;
    begin
        DashPosition := StrPos(Value, '-');
        if DashPosition = 0 then
            exit(Value);
        Base := CopyStr(Value, 1, DashPosition - 1);
        Suffix := CopyStr(Value, DashPosition + 1);
        if not IsLoadShaped(Base) then
            exit(Value);
        if (Suffix <> '') and (IsDigits(Suffix) or LoadNoSuffixes().Contains(Suffix)) then
            exit(CopyStr(Base, 1, 20));
        exit(Value);
    end;

    // Stricter than not IsDocumentNo: anything that isn't <prefix><load><suffix> is refused, whatever it is.
    procedure IsLoadNo(Value: Code[20]; DocumentNo: Code[20]): Boolean
    var
        Prefix: Text;
    begin
        if (Value = '') or (Value = DocumentNo) then
            exit(false);
        foreach Prefix in LoadNoPrefixes() do
            if CopyStr(Value, 1, StrLen(Prefix)) = Prefix then
                exit(IsLoadShaped(StripLoadNoSuffix(CopyStr(Value, StrLen(Prefix) + 1, MaxStrLen(Value)))));
        exit(IsLoadShaped(StripLoadNoSuffix(Value)));
    end;

    local procedure ResolveFromTexts(Candidate: Code[20]; var LineTexts: List of [Text]; ExternalLoadNo: Code[20]; var SeveralLoads: Boolean): Code[20]
    var
        LoadNo: Code[20];
    begin
        LoadNo := FindLineLoadNo(LineTexts, SeveralLoads);
        if LoadNo <> '' then
            exit(LoadNo);
        if (ExternalLoadNo <> '') and not SeveralLoads then
            exit(ExternalLoadNo);
        // An AL-<load> invoice can be numbered with its own load.
        if IsLoadNo(Candidate, '') then
            exit(Candidate);
        exit('');
    end;

    // Settlement vouchers list many loads, so a load counts only when every line that names one names the same.
    local procedure FindLineLoadNo(var LineTexts: List of [Text]; var SeveralLoads: Boolean): Code[20]
    var
        LineText: Text;
        LoadNo, LineLoadNo : Code[20];
    begin
        SeveralLoads := false;
        foreach LineText in LineTexts do
            if FindLoadNoInLine(LineText, LineLoadNo) then begin
                if (LoadNo <> '') and (LoadNo <> LineLoadNo) then begin
                    SeveralLoads := true;
                    exit('');
                end;
                LoadNo := LineLoadNo;
            end;
        exit(LoadNo);
    end;

    local procedure FindLoadNoInLine(LineText: Text; var LoadNo: Code[20]): Boolean
    begin
        if FindLoadNoAfterKeyword(LineText, LoadNo) then
            exit(true);
        exit(FindLeadingLoadNo(LineText, LoadNo));
    end;

    // A bare number here can also be a repair order, check or batch number, so it needs a posted invoice for that load.
    local procedure FindSalesExternalLoadNo(ExternalDocumentNo: Text): Code[20]
    var
        LoadNo: Code[20];
    begin
        if FindLoadNoAfterKeyword(ExternalDocumentNo, LoadNo) then
            exit(LoadNo);
        if FindStandaloneLoadNo(ExternalDocumentNo, LoadNo) then
            if PostedInvoiceExistsForLoad(LoadNo) then
                exit(LoadNo);
        exit('');
    end;

    // A bare number here is the vendor's own invoice number.
    local procedure FindPurchInvoiceExternalLoadNo(VendorInvoiceNo: Text): Code[20]
    var
        LoadNo: Code[20];
    begin
        if FindLoadNoAfterKeyword(VendorInvoiceNo, LoadNo) then
            exit(LoadNo);
        exit('');
    end;

    // Customer fines and claims are entered with the load as credit memo number, often before the load is invoiced.
    local procedure FindPurchCrMemoExternalLoadNo(VendorCrMemoNo: Text): Code[20]
    var
        LoadNo: Code[20];
    begin
        if FindLoadNoAfterKeyword(VendorCrMemoNo, LoadNo) then
            exit(LoadNo);
        if FindStandaloneLoadNo(VendorCrMemoNo, LoadNo) then
            exit(LoadNo);
        exit('');
    end;

    local procedure PostedInvoiceExistsForLoad(LoadNo: Code[20]): Boolean
    var
        SalesInvoiceHeader: Record "Sales Invoice Header";
        PurchInvHeader: Record "Purch. Inv. Header";
    begin
        SalesInvoiceHeader.SetCurrentKey("Pre-Assigned No.");
        SalesInvoiceHeader.SetRange("Pre-Assigned No.", LoadNo);
        if not SalesInvoiceHeader.IsEmpty() then
            exit(true);
        PurchInvHeader.SetCurrentKey("Pre-Assigned No.");
        PurchInvHeader.SetRange("Pre-Assigned No.", LoadNo);
        exit(not PurchInvHeader.IsEmpty());
    end;

    procedure FindLoadNoAfterKeyword(Value: Text; var LoadNo: Code[20]): Boolean
    var
        Keywords: Text;
        Keyword: Text;
        LowerValue: Text;
        Position: Integer;
    begin
        LowerValue := LowerCase(Value);
        Keywords := LoadKeywordsTok;
        foreach Keyword in Keywords.Split(',') do begin
            Position := IndexOf(LowerValue, Keyword, 1);
            while Position > 0 do begin
                if ReadLoadNoAfterKeyword(LowerValue, Position, StrLen(Keyword), LoadNo) then
                    exit(true);
                Position := IndexOf(LowerValue, Keyword, Position + StrLen(Keyword));
            end;
        end;
        exit(false);
    end;

    local procedure ReadLoadNoAfterKeyword(Value: Text; KeywordPosition: Integer; KeywordLength: Integer; var LoadNo: Code[20]): Boolean
    var
        Position, DigitsEnd : Integer;
    begin
        if KeywordPosition > 1 then
            if IsLetter(Value[KeywordPosition - 1]) then
                exit(false);
        Position := SkipSeparators(Value, KeywordPosition + KeywordLength);
        if CopyStr(Value, Position, StrLen(LoadNoWordTok)) = LoadNoWordTok then
            if SkipSeparators(Value, Position + StrLen(LoadNoWordTok)) > Position + StrLen(LoadNoWordTok) then
                Position := SkipSeparators(Value, Position + StrLen(LoadNoWordTok));
        DigitsEnd := DigitRunEnd(Value, Position);
        if DigitsEnd = Position then
            exit(false);
        exit(TakeLoadNo(Value, Position, DigitsEnd, LoadNo));
    end;

    local procedure FindLeadingLoadNo(Value: Text; var LoadNo: Code[20]): Boolean
    begin
        exit(TakeLoadNo(Value, 1, DigitRunEnd(Value, 1), LoadNo));
    end;

    procedure FindStandaloneLoadNo(Value: Text; var LoadNo: Code[20]): Boolean
    var
        Position, DigitsEnd : Integer;
    begin
        Position := 1;
        while Position <= StrLen(Value) do begin
            DigitsEnd := DigitRunEnd(Value, Position);
            if DigitsEnd > Position then begin
                if Position = 1 then begin
                    if TakeLoadNo(Value, Position, DigitsEnd, LoadNo) then
                        exit(true);
                end else
                    if not IsLetter(Value[Position - 1]) then
                        if TakeLoadNo(Value, Position, DigitsEnd, LoadNo) then
                            exit(true);
                Position := DigitsEnd;
            end else
                Position += 1;
        end;
        exit(false);
    end;

    local procedure TakeLoadNo(Value: Text; DigitsStart: Integer; DigitsEnd: Integer; var LoadNo: Code[20]): Boolean
    var
        Digits: Text;
    begin
        if DigitsEnd <= StrLen(Value) then
            if IsLetter(Value[DigitsEnd]) then
                exit(false);
        Digits := CopyStr(Value, DigitsStart, DigitsEnd - DigitsStart);
        if not IsLoadShaped(Digits) then
            exit(false);
        LoadNo := CopyStr(Digits, 1, MaxStrLen(LoadNo));
        exit(true);
    end;

    local procedure SkipSeparators(Value: Text; Position: Integer): Integer
    begin
        while (Position <= StrLen(Value)) and (StrPos(LoadNoSeparatorsTok, Format(Value[Position])) > 0) do
            Position += 1;
        exit(Position);
    end;

    // Returns the position just after the run of digits that starts at Position (Position itself when none).
    local procedure DigitRunEnd(Value: Text; Position: Integer): Integer
    begin
        while (Position <= StrLen(Value)) and IsDigit(Value[Position]) do
            Position += 1;
        exit(Position);
    end;

    local procedure IndexOf(Value: Text; Pattern: Text; StartPosition: Integer): Integer
    var
        RelativePosition: Integer;
    begin
        if StartPosition > StrLen(Value) then
            exit(0);
        RelativePosition := StrPos(CopyStr(Value, StartPosition), Pattern);
        if RelativePosition = 0 then
            exit(0);
        exit(StartPosition + RelativePosition - 1);
    end;

    local procedure IsLoadShaped(Value: Text): Boolean
    begin
        exit(IsDigits(Value) and (StrLen(Value) = LoadNoDigits()) and not Value.StartsWith('0'));
    end;

    local procedure IsDigits(Value: Text): Boolean
    var
        Position: Integer;
    begin
        if Value = '' then
            exit(false);
        for Position := 1 to StrLen(Value) do
            if not IsDigit(Value[Position]) then
                exit(false);
        exit(true);
    end;

    local procedure IsDigit(Character: Char): Boolean
    begin
        exit((Character >= '0') and (Character <= '9'));
    end;

    local procedure IsLetter(Character: Char): Boolean
    begin
        exit(((Character >= 'a') and (Character <= 'z')) or ((Character >= 'A') and (Character <= 'Z')));
    end;

    local procedure LeadingNonDigits(Value: Text): Text
    var
        Position: Integer;
    begin
        Position := 1;
        while (Position <= StrLen(Value)) and not IsDigit(Value[Position]) do
            Position += 1;
        exit(CopyStr(Value, 1, Position - 1));
    end;

    local procedure NoSeriesPrefix(NoSeriesCode: Code[20]): Text
    var
        NoSeriesLine: Record "No. Series Line";
    begin
        NoSeriesLine.SetRange("Series Code", NoSeriesCode);
        NoSeriesLine.SetLoadFields("Starting No.");
        if not NoSeriesLine.FindLast() then
            exit('');
        exit(LeadingNonDigits(NoSeriesLine."Starting No."));
    end;

    local procedure DocumentNoPrefixes(): List of [Text]
    var
        Prefixes: Text;
    begin
        Prefixes := DocumentNoPrefixesTok;
        exit(Prefixes.Split(','));
    end;

    local procedure LoadNoSuffixes(): List of [Text]
    var
        Suffixes: Text;
    begin
        Suffixes := LoadNoSuffixesTok;
        exit(Suffixes.Split(','));
    end;

    local procedure LoadNoPrefixes(): List of [Text]
    var
        Prefixes: Text;
    begin
        Prefixes := LoadNoPrefixesTok;
        exit(Prefixes.Split(','));
    end;

    local procedure LoadNoDigits(): Integer
    begin
        exit(7);
    end;


    procedure GetSalesCrMemoHeaderLoadNo(SalesCrMemoHeader: Record "Sales Cr.Memo Header"): Code[20]
    var
        RecRef: RecordRef;
    begin
        RecRef.GetTable(SalesCrMemoHeader);
        if not RecRef.FieldExist(PopulateEntryLoadNos.SalesCreditMemoLoadNoFieldNo()) then
            exit('');
        exit(RecRef.Field(PopulateEntryLoadNos.SalesCreditMemoLoadNoFieldNo()).Value());
    end;

    procedure GetPurchCrMemoHeaderLoadNo(PurchCrMemoHdr: Record "Purch. Cr. Memo Hdr."): Code[20]
    var
        RecRef: RecordRef;
    begin
        RecRef.GetTable(PurchCrMemoHdr);
        if not RecRef.FieldExist(PopulateEntryLoadNos.PurchaseCreditMemoLoadNoFieldNo()) then
            exit('');
        exit(RecRef.Field(PopulateEntryLoadNos.PurchaseCreditMemoLoadNoFieldNo()).Value());
    end;


    // Posting copies the unposted header's Load No. (Nalashaa fills it from the invoice's Pre-Assigned No., often a
    // draft INV number or <load>-N / <load>-WO). Only a blank, document-number or suffixed value is replaced, and
    // never by a document number. Without a single load a document number is blanked.
    // The caller's record is refreshed because Sales-Post modifies it again in FinalizePosting.
    procedure UpdatePostedSalesCrMemoLoadNo(var SalesCrMemoHeader: Record "Sales Cr.Memo Header"; LoadNo: Code[20])
    var
        RecRef: RecordRef;
    begin
        RecRef.GetTable(SalesCrMemoHeader);
        if not ReplacePostedHeaderLoadNo(RecRef, PopulateEntryLoadNos.SalesCreditMemoLoadNoFieldNo(), LoadNo, SalesCrMemoHeader."No.", SalesCrMemoHeader."Pre-Assigned No. Series") then
            exit;
        RecRef.SetTable(SalesCrMemoHeader);
    end;

    procedure UpdatePostedPurchCrMemoLoadNo(var PurchCrMemoHdr: Record "Purch. Cr. Memo Hdr."; LoadNo: Code[20])
    var
        RecRef: RecordRef;
    begin
        RecRef.GetTable(PurchCrMemoHdr);
        if not ReplacePostedHeaderLoadNo(RecRef, PopulateEntryLoadNos.PurchaseCreditMemoLoadNoFieldNo(), LoadNo, PurchCrMemoHdr."No.", PurchCrMemoHdr."Pre-Assigned No. Series") then
            exit;
        RecRef.SetTable(PurchCrMemoHdr);
    end;

    local procedure ReplacePostedHeaderLoadNo(var RecRef: RecordRef; LoadNoFieldNo: Integer; LoadNo: Code[20]; DocumentNo: Code[20]; NoSeriesCode: Code[20]): Boolean
    var
        CurrentLoadNo: Code[20];
    begin
        if not RecRef.FieldExist(LoadNoFieldNo) then
            exit(false);
        CurrentLoadNo := RecRef.Field(LoadNoFieldNo).Value();
        if LoadNo = '' then begin
            if (CurrentLoadNo = '') or IsLoadNo(CurrentLoadNo, '') or not IsDocumentNo(CurrentLoadNo, DocumentNo, NoSeriesCode) then
                exit(false);
        end else
            if IsDocumentNo(LoadNo, DocumentNo, NoSeriesCode) then
                exit(false);
        if CurrentLoadNo = LoadNo then
            exit(false);
        if not IsDocumentNo(CurrentLoadNo, DocumentNo, NoSeriesCode) then
            if StripLoadNoSuffix(CurrentLoadNo) = CurrentLoadNo then
                exit(false);
        RecRef.Field(LoadNoFieldNo).Value(LoadNo);
        RecRef.Modify(false);
        exit(true);
    end;


    procedure SetCustLedgerEntryLoadNo(EntryNo: Integer; LoadNo: Code[20])
    var
        CustLedgerEntry: Record "Cust. Ledger Entry";
    begin
        CustLedgerEntry.Get(EntryNo);
        if PopulateEntryLoadNos.GetCustLedgerEntryLoadNoValue(CustLedgerEntry) = LoadNo then
            exit;
        PopulateEntryLoadNos.SetCustLedgerEntryLoadNoValue(CustLedgerEntry, LoadNo);
        CustLedgerEntry.Modify(false);
    end;

    procedure SetCustLedgerEntryDescription(EntryNo: Integer; Description: Text[100])
    var
        CustLedgerEntry: Record "Cust. Ledger Entry";
    begin
        CustLedgerEntry.Get(EntryNo);
        if CustLedgerEntry.Description = Description then
            exit;
        CustLedgerEntry.Description := Description;
        CustLedgerEntry.Modify(false);
    end;

    procedure SetVendorLedgerEntryLoadNo(EntryNo: Integer; LoadNo: Code[20])
    var
        VendorLedgerEntry: Record "Vendor Ledger Entry";
    begin
        VendorLedgerEntry.Get(EntryNo);
        if PopulateEntryLoadNos.GetVendorLedgerEntryLoadNoValue(VendorLedgerEntry) = LoadNo then
            exit;
        PopulateEntryLoadNos.SetVendorLedgerEntryLoadNoValue(VendorLedgerEntry, LoadNo);
        VendorLedgerEntry.Modify(false);
    end;

    procedure SetVendorLedgerEntryDescription(EntryNo: Integer; Description: Text[100])
    var
        VendorLedgerEntry: Record "Vendor Ledger Entry";
    begin
        VendorLedgerEntry.Get(EntryNo);
        if VendorLedgerEntry.Description = Description then
            exit;
        VendorLedgerEntry.Description := Description;
        VendorLedgerEntry.Modify(false);
    end;

    procedure SetSalesInvoicePostingDescription(DocumentNo: Code[20]; PostingDescription: Text[100])
    var
        SalesInvoiceHeader: Record "Sales Invoice Header";
    begin
        SalesInvoiceHeader.Get(DocumentNo);
        if SalesInvoiceHeader."Posting Description" = PostingDescription then
            exit;
        SalesInvoiceHeader."Posting Description" := PostingDescription;
        SalesInvoiceHeader.Modify(false);
    end;

    procedure SetSalesCrMemoPostingDescription(DocumentNo: Code[20]; PostingDescription: Text[100])
    var
        SalesCrMemoHeader: Record "Sales Cr.Memo Header";
    begin
        SalesCrMemoHeader.Get(DocumentNo);
        if SalesCrMemoHeader."Posting Description" = PostingDescription then
            exit;
        SalesCrMemoHeader."Posting Description" := PostingDescription;
        SalesCrMemoHeader.Modify(false);
    end;

    procedure SetSalesCrMemoLoadNo(DocumentNo: Code[20]; LoadNo: Code[20])
    var
        SalesCrMemoHeader: Record "Sales Cr.Memo Header";
        RecRef: RecordRef;
    begin
        SalesCrMemoHeader.Get(DocumentNo);
        RecRef.GetTable(SalesCrMemoHeader);
        if not RecRef.FieldExist(PopulateEntryLoadNos.SalesCreditMemoLoadNoFieldNo()) then
            exit;
        if Format(RecRef.Field(PopulateEntryLoadNos.SalesCreditMemoLoadNoFieldNo()).Value()) = LoadNo then
            exit;
        RecRef.Field(PopulateEntryLoadNos.SalesCreditMemoLoadNoFieldNo()).Value(LoadNo);
        RecRef.Modify(false);
    end;

    procedure SetPurchInvoicePostingDescription(DocumentNo: Code[20]; PostingDescription: Text[100])
    var
        PurchInvHeader: Record "Purch. Inv. Header";
    begin
        PurchInvHeader.Get(DocumentNo);
        if PurchInvHeader."Posting Description" = PostingDescription then
            exit;
        PurchInvHeader."Posting Description" := PostingDescription;
        PurchInvHeader.Modify(false);
    end;

    procedure SetPurchCrMemoPostingDescription(DocumentNo: Code[20]; PostingDescription: Text[100])
    var
        PurchCrMemoHdr: Record "Purch. Cr. Memo Hdr.";
    begin
        PurchCrMemoHdr.Get(DocumentNo);
        if PurchCrMemoHdr."Posting Description" = PostingDescription then
            exit;
        PurchCrMemoHdr."Posting Description" := PostingDescription;
        PurchCrMemoHdr.Modify(false);
    end;

    procedure SetPurchCrMemoLoadNo(DocumentNo: Code[20]; LoadNo: Code[20])
    var
        PurchCrMemoHdr: Record "Purch. Cr. Memo Hdr.";
        RecRef: RecordRef;
    begin
        PurchCrMemoHdr.Get(DocumentNo);
        RecRef.GetTable(PurchCrMemoHdr);
        if not RecRef.FieldExist(PopulateEntryLoadNos.PurchaseCreditMemoLoadNoFieldNo()) then
            exit;
        if Format(RecRef.Field(PopulateEntryLoadNos.PurchaseCreditMemoLoadNoFieldNo()).Value()) = LoadNo then
            exit;
        RecRef.Field(PopulateEntryLoadNos.PurchaseCreditMemoLoadNoFieldNo()).Value(LoadNo);
        RecRef.Modify(false);
    end;
}
