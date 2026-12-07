{ homeDirectory, isDarwin, stateHome }:
let
  ghqRoot = "${homeDirectory}/workspace/ghq";
  githubDir = repository: "${ghqRoot}/github.com/${repository}";
  checkout = repository: {
    inherit repository;
    dir = githubDir repository;
  };
  paperNotes = checkout "mkt3/paper-notes";
  skkDictionary = checkout "mkt3/skk-dict";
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
    skkDictionary
    paperNotes
    ;
  skkDictionaryDir = skkDictionary.dir;
  paperNotesDir = paperNotes.dir;
  dotfilesDir = githubDir "mkt3/dotfiles";
  skkDictionaryFile = "${skkDictionary.dir}/SKK-JISYO.shared";
  orgRoamPaperDir = "${orgRoamDir}/reference/paper";
  orgClockTaskFile = "${stateHome}/emacs/org-clock-current-task.txt";
  paperNotesPapersDir = "${paperNotes.dir}/papers";
}
