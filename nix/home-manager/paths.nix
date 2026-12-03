{ homeDirectory, isDarwin }:
let
  repositoryDir = "${homeDirectory}/workspace/ghq/github.com/mkt3";
  skkDictionaryDir = "${repositoryDir}/skk-dict";
  dataDir = "${homeDirectory}/${if isDarwin then "GoogleDrive/local_data_dir" else "Nextcloud"}";
  orgDir = "${dataDir}/orgnotes";
in
{
  inherit dataDir orgDir skkDictionaryDir;
  skkDictionaryFile = "${skkDictionaryDir}/SKK-JISYO.shared";
  orgRoamDir = "${orgDir}/roam";
  paperNotesDir = "${repositoryDir}/paper-notes";
}
