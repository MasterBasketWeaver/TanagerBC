codeunit 80206 "BA Load No. Mgt."
{
    // Ledger entries and posted documents are indirect-modify only under the SaaS license.
    Permissions = tabledata "Cust. Ledger Entry" = rm,
        tabledata "Vendor Ledger Entry" = rm,
        tabledata "Sales Invoice Header" = rm,
        tabledata "Sales Cr.Memo Header" = rm,
        tabledata "Purch. Inv. Header" = rm,
        tabledata "Purch. Cr. Memo Hdr." = rm;

    var
        PopulateEntryLoadNos: Codeunit "BA Populate Entry Load Nos.";
        // Pre-Assigned Nos. with these prefixes are draft or posted document numbers, not loads.
        DocumentNoPrefixesTok: Label 'INV,PSI-,PPI-,PCM,VCH,CM', Locked = true;
        LoadKeywordTok: Label 'load', Locked = true;
        LoadNoWordTok: Label 'no', Locked = true;
        WriteOffSuffixTok: Label 'WO', Locked = true;
        LoadNoSeparatorsTok: Label ' #:/.=-', Locked = true;


    procedure ResolveSalesInvoiceLoadNo(SalesInvoiceHeader: Record "Sales Invoice Header"): Code[20]
    var
        SalesInvoiceLine: Record "Sales Invoice Line";
        LineTexts: List of [Text];
    begin
        if not IsDocumentNo(SalesInvoiceHeader."Pre-Assigned No.", SalesInvoiceHeader."No.", SalesInvoiceHeader."Pre-Assigned No. Series") then
            exit(StripLoadNoSuffix(SalesInvoiceHeader."Pre-Assigned No."));
        SalesInvoiceLine.SetRange("Document No.", SalesInvoiceHeader."No.");
        SalesInvoiceLine.SetLoadFields(Description, "Description 2");
        if SalesInvoiceLine.FindSet() then
            repeat
                LineTexts.Add(SalesInvoiceLine.Description);
                LineTexts.Add(SalesInvoiceLine."Description 2");
            until SalesInvoiceLine.Next() = 0;
        exit(ResolveFromTexts(SalesInvoiceHeader."Pre-Assigned No.", SalesInvoiceHeader."No.", LineTexts, SalesInvoiceHeader."External Document No."));
    end;

    procedure ResolveSalesCrMemoLoadNo(SalesCrMemoHeader: Record "Sales Cr.Memo Header"): Code[20]
    var
        SalesCrMemoLine: Record "Sales Cr.Memo Line";
        LineTexts: List of [Text];
        Candidate: Code[20];
    begin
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
        exit(ResolveFromTexts(Candidate, SalesCrMemoHeader."No.", LineTexts, SalesCrMemoHeader."External Document No."));
    end;

    procedure ResolvePurchInvoiceLoadNo(PurchInvHeader: Record "Purch. Inv. Header"): Code[20]
    var
        PurchInvLine: Record "Purch. Inv. Line";
        LineTexts: List of [Text];
    begin
        if not IsDocumentNo(PurchInvHeader."Pre-Assigned No.", PurchInvHeader."No.", PurchInvHeader."Pre-Assigned No. Series") then
            exit(StripLoadNoSuffix(PurchInvHeader."Pre-Assigned No."));
        PurchInvLine.SetRange("Document No.", PurchInvHeader."No.");
        PurchInvLine.SetLoadFields(Description, "Description 2");
        if PurchInvLine.FindSet() then
            repeat
                LineTexts.Add(PurchInvLine.Description);
                LineTexts.Add(PurchInvLine."Description 2");
            until PurchInvLine.Next() = 0;
        exit(ResolveFromTexts(PurchInvHeader."Pre-Assigned No.", PurchInvHeader."No.", LineTexts, PurchInvHeader."Vendor Invoice No."));
    end;

    procedure ResolvePurchCrMemoLoadNo(PurchCrMemoHdr: Record "Purch. Cr. Memo Hdr."): Code[20]
    var
        PurchCrMemoLine: Record "Purch. Cr. Memo Line";
        LineTexts: List of [Text];
        Candidate: Code[20];
    begin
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
        exit(ResolveFromTexts(Candidate, PurchCrMemoHdr."No.", LineTexts, PurchCrMemoHdr."Vendor Cr. Memo No."));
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
        if (Suffix <> '') and (IsDigits(Suffix) or (Suffix = WriteOffSuffixTok)) then
            exit(CopyStr(Base, 1, 20));
        exit(Value);
    end;

    local procedure ResolveFromTexts(Candidate: Code[20]; DocumentNo: Code[20]; var LineTexts: List of [Text]; ExternalDocumentNo: Text): Code[20]
    var
        LineText: Text;
        LoadNo: Code[20];
    begin
        foreach LineText in LineTexts do
            if FindLoadNoAfterKeyword(LineText, LoadNo) then
                exit(LoadNo);
        if FindStandaloneLoadNo(ExternalDocumentNo, LoadNo) then
            exit(LoadNo);
        // Nothing better found: keep the old value (as before this rule existed), but never the document's own No.
        if Candidate = DocumentNo then
            exit('');
        exit(Candidate);
    end;

    procedure FindLoadNoAfterKeyword(Value: Text; var LoadNo: Code[20]): Boolean
    var
        LowerValue: Text;
        Position, NextPosition : Integer;
    begin
        LowerValue := LowerCase(Value);
        Position := IndexOf(LowerValue, LoadKeywordTok, 1);
        while Position > 0 do begin
            if ReadLoadNoAfterKeyword(LowerValue, Position, LoadNo) then
                exit(true);
            NextPosition := Position + StrLen(LoadKeywordTok);
            Position := IndexOf(LowerValue, LoadKeywordTok, NextPosition);
        end;
        exit(false);
    end;

    local procedure ReadLoadNoAfterKeyword(Value: Text; KeywordPosition: Integer; var LoadNo: Code[20]): Boolean
    var
        Position, DigitsEnd : Integer;
    begin
        if KeywordPosition > 1 then
            if IsLetter(Value[KeywordPosition - 1]) then
                exit(false);
        Position := SkipSeparators(Value, KeywordPosition + StrLen(LoadKeywordTok));
        if CopyStr(Value, Position, StrLen(LoadNoWordTok)) = LoadNoWordTok then
            if SkipSeparators(Value, Position + StrLen(LoadNoWordTok)) > Position + StrLen(LoadNoWordTok) then
                Position := SkipSeparators(Value, Position + StrLen(LoadNoWordTok));
        DigitsEnd := DigitRunEnd(Value, Position);
        if DigitsEnd = Position then
            exit(false);
        exit(TakeLoadNo(Value, Position, DigitsEnd, LoadNo));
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
        exit(IsDigits(Value) and (StrLen(Value) >= MinLoadNoDigits()) and (StrLen(Value) <= MaxLoadNoDigits()));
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

    procedure MinLoadNoDigits(): Integer
    begin
        exit(6);
    end;

    procedure MaxLoadNoDigits(): Integer
    begin
        exit(8);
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
    // draft INV number). Only a blank or document-number value is replaced, and never by a document number.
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
        if IsDocumentNo(LoadNo, DocumentNo, NoSeriesCode) then
            exit(false);
        CurrentLoadNo := RecRef.Field(LoadNoFieldNo).Value();
        if CurrentLoadNo = LoadNo then
            exit(false);
        if not IsDocumentNo(CurrentLoadNo, DocumentNo, NoSeriesCode) then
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
