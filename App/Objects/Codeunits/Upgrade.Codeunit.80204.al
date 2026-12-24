codeunit 80204 "BA Upgrade"
{
    Subtype = Upgrade;


    trigger OnUpgradePerCompany()
    var
        Install: Codeunit "BA Install";
    begin
        Install.InstallData();
        FixApprovedLoadNos();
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

    var
        ApprovedLoadNoFixesTagTok: Label 'BA-ApprovedLoadNoFixes-20261224', Locked = true;
}
