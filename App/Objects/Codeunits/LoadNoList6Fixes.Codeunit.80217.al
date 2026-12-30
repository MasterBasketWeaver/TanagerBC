codeunit 80217 "BA Load No. List 6 Fixes"
{
    // The G/L entries of the client's sixth Load No. list (Load No. only), run once by the upgrade to 28.0.1.34 after
    // lists 3 and 4. 11 more entries of the list are corrected to the same load by list 4 (codeunit 80214).
    Access = Internal;

    var
        ApprovedLoadNoFixes: Codeunit "BA Approved Load No. Fixes";


    procedure CorrectEntries()
    begin
        if not ApprovedLoadNoFixes.IsApprovedCompany() then
            exit;
        CorrectListedEntries();
    end;

    // Entry No., Document No., Load No. before, Load No. after
    local procedure CorrectListedEntries()
    begin
        CorrectGLEntry(88041, 'VCH007881', 'VCH007881', '1015395');
        CorrectGLEntry(88043, 'VCH007881', 'VCH007881', '1015395');
        CorrectGLEntry(88044, 'VCH007881', 'VCH007881', '1015395');
        CorrectGLEntry(88045, 'VCH007881', 'VCH007881', '1015395');
        CorrectGLEntry(88046, 'VCH007881', 'VCH007881', '1015395');
        CorrectGLEntry(105925, 'PCM000417', 'VCH009470', '1016435');
        CorrectGLEntry(105926, 'PCM000417', 'VCH009470', '1016435');
        CorrectGLEntry(105955, 'PCM000421', 'VCH008979', '1018927');
        CorrectGLEntry(105956, 'PCM000421', 'VCH008979', '1018927');
        CorrectGLEntry(105957, 'PCM000421', 'VCH008979', '1018927');
        CorrectGLEntry(144195, 'PCM000555', 'VCH010842', '1021688');
        CorrectGLEntry(144196, 'PCM000555', 'VCH010842', '1021688');
        CorrectGLEntry(233556, 'PCM000725', 'VCH018375', '1033749');
        CorrectGLEntry(233557, 'PCM000725', 'VCH018375', '1033749');
        CorrectGLEntry(236858, 'PCM000738', 'VCH021866', '1029302');
        CorrectGLEntry(1033973, 'VCH057905', 'VCH057905', '1097727');
        CorrectGLEntry(1072068, 'VCH067423', 'VCH067423', '1094306');
        CorrectGLEntry(1200546, 'VCH076630', 'VCH076630', '1119255');
        CorrectGLEntry(1282856, 'VCH081700', 'VCH081700', '1124713');
        CorrectGLEntry(1282857, 'VCH081700', 'VCH081700', '1124713');
        CorrectGLEntry(1282859, 'VCH081699', 'VCH081699', '1127148');
        CorrectGLEntry(1323823, 'VCH086302', 'VCH086302', '1131610');
        CorrectGLEntry(1323824, 'VCH086302', 'VCH086302', '1131610');
        CorrectGLEntry(1323825, 'VCH086302', 'VCH086302', '1131610');
        CorrectGLEntry(1519062, 'VCH000004341', 'VCH000004341', '1161879');
        CorrectGLEntry(1560552, 'PCM001797', 'VCH110330', '1027741');
        CorrectGLEntry(1560641, 'PCM001828', 'VCH110373', '1027672');
        CorrectGLEntry(1560645, 'PCM001830', 'VCH110346', '1027851');
        CorrectGLEntry(1565816, 'VCH000009879', 'VCH000009879', '1100760');
        CorrectGLEntry(1584154, 'VCH000012605', 'VCH000012605', '1159888');
        CorrectGLEntry(1615348, 'VCH101224', 'VCH101224', '1163247');
        CorrectGLEntry(1615349, 'VCH101224', 'VCH101224', '1163247');
        CorrectGLEntry(1615350, 'VCH101224', 'VCH101224', '1163247');
        CorrectGLEntry(1624840, 'VCH101776', 'VCH101776', '1171133');
        CorrectGLEntry(1720003, 'BOBTAIL 2.23.2026', '', '1167194');
        CorrectGLEntry(1782540, 'RTS REFUND', '', '1188107');
        CorrectGLEntry(2023404, 'VCH024079', '1037711', '1036620');
        CorrectGLEntry(2023697, 'VCH000009285', 'VCH000009285', '1159364');
        CorrectGLEntry(2023698, 'VCH000009285', 'VCH000009285', '1159364');
        CorrectGLEntry(2023915, 'VCH067423', 'VCH067423', '1094306');
        CorrectGLEntry(2023916, 'VCH067423', 'VCH067423', '1094306');
        CorrectGLEntry(2025533, 'VCH000009878', 'VCH000009878', '1165634');
        CorrectGLEntry(2025534, 'VCH000009878', 'VCH000009878', '1165634');
        CorrectGLEntry(2025535, 'VCH000009878', 'VCH000009878', '1165634');
        CorrectGLEntry(2025536, 'VCH000009878', 'VCH000009878', '1165634');
        CorrectGLEntry(2025647, 'VCH000010161', 'VCH000010161', '1163908');
        CorrectGLEntry(2025648, 'VCH000010161', 'VCH000010161', '1163908');
        CorrectGLEntry(2025649, 'VCH000010161', 'VCH000010161', '1163908');
        CorrectGLEntry(2025650, 'VCH000010161', 'VCH000010161', '1163908');
        CorrectGLEntry(2027293, 'VCH000009878', 'VCH000009878', '1165634');
        CorrectGLEntry(2027294, 'VCH000009878', 'VCH000009878', '1165634');
        CorrectGLEntry(2027295, 'VCH000009878', 'VCH000009878', '1165634');
        CorrectGLEntry(2027296, 'VCH000009878', 'VCH000009878', '1165634');
        CorrectGLEntry(2027407, 'VCH000010161', 'VCH000010161', '1163908');
        CorrectGLEntry(2027408, 'VCH000010161', 'VCH000010161', '1163908');
        CorrectGLEntry(2027409, 'VCH000010161', 'VCH000010161', '1163908');
        CorrectGLEntry(2027410, 'VCH000010161', 'VCH000010161', '1163908');
        CorrectGLEntry(2038157, 'REFUND CDE CAPITAL', '', '1157608');
        CorrectGLEntry(2038159, 'RETURN SETTLEMENT', '', '1182473');
        CorrectGLEntry(2326597, 'VCH007881', 'VCH007881', '1015395');
        CorrectGLEntry(2326598, 'VCH007881', 'VCH007881', '1015395');
        CorrectGLEntry(2326599, 'VCH007881', 'VCH007881', '1015395');
        CorrectGLEntry(2326600, 'VCH007881', 'VCH007881', '1015395');
        CorrectGLEntry(2327407, 'VCH009805', 'VCH009805', '1014121');
        CorrectGLEntry(2327408, 'VCH009805', 'VCH009805', '1014121');
        CorrectGLEntry(2554129, 'PCM000465', 'VCH011018', '1014995');
        CorrectGLEntry(2838683, 'VCH020848', '', '1039857');
        CorrectGLEntry(3183516, 'VCH000009011', 'VCH000009011', '1161354');
        CorrectGLEntry(3183517, 'VCH000009011', 'VCH000009011', '1161354');
        CorrectGLEntry(3183519, 'VCH000009011', 'VCH000009011', '1161354');
        CorrectGLEntry(3183738, 'VCH000009285', 'VCH000009285', '1159364');
        CorrectGLEntry(3183739, 'VCH000009285', 'VCH000009285', '1159364');
        CorrectGLEntry(3183741, 'VCH000009285', 'VCH000009285', '1159364');
        CorrectGLEntry(3183746, 'VCH000009287', 'VCH000009287', '1163378');
        CorrectGLEntry(3183747, 'VCH000009287', 'VCH000009287', '1163378');
        CorrectGLEntry(3183749, 'VCH000009287', 'VCH000009287', '1163378');
        CorrectGLEntry(3183778, 'VCH000009296', 'VCH000009296', '1164366');
        CorrectGLEntry(3183779, 'VCH000009296', 'VCH000009296', '1164366');
        CorrectGLEntry(3183781, 'VCH000009296', 'VCH000009296', '1164366');
        CorrectGLEntry(3184610, 'VCH000009878', 'VCH000009878', '1165634');
        CorrectGLEntry(3184611, 'VCH000009878', 'VCH000009878', '1165634');
        CorrectGLEntry(3184613, 'VCH000009878', 'VCH000009878', '1165634');
        CorrectGLEntry(3184750, 'VCH000010161', 'VCH000010161', '1163908');
        CorrectGLEntry(3184751, 'VCH000010161', 'VCH000010161', '1163908');
        CorrectGLEntry(3184753, 'VCH000010161', 'VCH000010161', '1163908');
        CorrectGLEntry(3186754, 'VCH007881', 'VCH007881', '1015395');
        CorrectGLEntry(3186755, 'VCH007881', 'VCH007881', '1015395');
        CorrectGLEntry(3186756, 'VCH007881', 'VCH007881', '1015395');
        CorrectGLEntry(3186757, 'VCH007881', 'VCH007881', '1015395');
        CorrectGLEntry(3187622, 'VCH009805', 'VCH009805', '1014121');
        CorrectGLEntry(3236208, 'VCH074299', 'VCH074299', '1116717');
        CorrectGLEntry(3236209, 'VCH074299', 'VCH074299', '1116717');
        CorrectGLEntry(3236210, 'VCH074299', 'VCH074299', '1116717');
        CorrectGLEntry(3243071, 'VCH081700', 'VCH081700', '1124713');
        CorrectGLEntry(3243072, 'VCH081700', 'VCH081700', '1124713');
        CorrectGLEntry(3243073, 'VCH081700', 'VCH081700', '1124713');
        CorrectGLEntry(3246279, 'VCH086302', 'VCH086302', '1131610');
        CorrectGLEntry(3246280, 'VCH086302', 'VCH086302', '1131610');
        CorrectGLEntry(3246281, 'VCH086302', 'VCH086302', '1131610');
        CorrectGLEntry(3246282, 'VCH086302', 'VCH086302', '1131610');
        CorrectGLEntry(3246283, 'VCH086302', 'VCH086302', '1131610');
        CorrectGLEntry(3265237, 'VCH101224', 'VCH101224', '1163247');
        CorrectGLEntry(3265238, 'VCH101224', 'VCH101224', '1163247');
        CorrectGLEntry(3265239, 'VCH101224', 'VCH101224', '1163247');
        CorrectGLEntry(3265240, 'VCH101224', 'VCH101224', '1163247');
        CorrectGLEntry(3383867, 'JE-PCM000465', 'VCH011018', '1014995');
    end;

    local procedure CorrectGLEntry(EntryNo: Integer; DocumentNo: Code[20]; ExpectedLoadNo: Code[20]; NewLoadNo: Code[20])
    begin
        ApprovedLoadNoFixes.CorrectGLEntry(EntryNo, DocumentNo, ExpectedLoadNo, NewLoadNo);
    end;
}