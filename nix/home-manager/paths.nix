{ homeDirectory, isDarwin }:
let
  ghqRoot = "${homeDirectory}/workspace/ghq";
  repositoryDir = "${ghqRoot}/github.com/mkt3";
  paperNotesDir = "${repositoryDir}/paper-notes";
  skkDictionaryDir = "${repositoryDir}/skk-dict";
  dataDir = "${homeDirectory}/${if isDarwin then "GoogleDrive/local_data_dir" else "Nextcloud"}";
  orgDir = "${dataDir}/orgnotes";
  orgRoamDir = "${orgDir}/roam";
in
{
  inherit
    ghqRoot
    dataDir
    orgDir
    orgRoamDir
    skkDictionaryDir
    paperNotesDir
    ;
  dotfilesDir = "${repositoryDir}/dotfiles";
  skkDictionaryFile = "${skkDictionaryDir}/SKK-JISYO.shared";
  orgRoamPaperDir = "${orgRoamDir}/reference/paper";
  orgClockTaskFileName = "org-clock-current-task.txt";
  paperNotesPapersDir = "${paperNotesDir}/papers";
}
