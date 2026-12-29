codeunit 80204 "BA Upgrade"
{
    Subtype = Upgrade;


    trigger OnUpgradePerCompany()
    var
        Install: Codeunit "BA Install";
    begin
        Install.InstallData();
        FixApprovedLoadNos();
        FixLoadNoList3();
    end;

    local procedure FixApprovedLoadNos()
    var
        ApprovedLoadNoFixes: Codeunit "BA Approved Load No. Fixes";
        UpgradeTag: Codeunit "Upgrade Tag";
    begin
        if not ApprovedLoadNoFixes.IsApprovedCompany() then
            exit;
        if UpgradeTag.HasUpgradeTag(ApprovedLoadNoFixesTagTok) then
            exit;
        ApprovedLoadNoFixes.CorrectApprovedEntries();
        UpgradeTag.SetUpgradeTag(ApprovedLoadNoFixesTagTok);
    end;

    local procedure FixLoadNoList3()
    var
        ApprovedLoadNoFixes: Codeunit "BA Approved Load No. Fixes";
        LoadNoList3Fixes: Codeunit "BA Load No. List 3 Fixes";
        UpgradeTag: Codeunit "Upgrade Tag";
    begin
        if not ApprovedLoadNoFixes.IsApprovedCompany() then
            exit;
        if UpgradeTag.HasUpgradeTag(LoadNoList3FixesTagTok) then
            exit;
        LoadNoList3Fixes.CorrectEntries();
        UpgradeTag.SetUpgradeTag(LoadNoList3FixesTagTok);
    end;

    var
        ApprovedLoadNoFixesTagTok: Label 'BA-ApprovedLoadNoFixes-20261224', Locked = true;
        LoadNoList3FixesTagTok: Label 'BA-LoadNoList3Listed-20261229', Locked = true;
}
