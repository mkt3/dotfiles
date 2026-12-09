;;; init --- SKK init file  -*- mode: emacs-lisp; coding: utf-8; lexical-binding: t -*-

;; skk server dict
;; (setq skk-server-host "localhost")
;; (setq skk-server-portnum 1178)

;; sticky shift
(setq skk-sticky-key ";")

;; "/" はそのまま入力する
(add-to-list 'skk-rom-kana-rule-list '("/" nil "/"))

;;; 変換時に改行でも確定
(setq skk-egg-like-newline t)

;; BSを押すと一つ前の候補を表示
(setq skk-delete-implies-kakutei nil)

;; "「"を入力したら"」"も自動で挿入する
(setq skk-auto-insert-paren t)

;; 句読点は , . を使う
;(setq-default skk-kutouten-type 'en)

;;変換時のundo情報を記録しない
(setq skk-undo-kakutei-word-only t)

;; モードラインの表示
(setq skk-latin-mode-string "[_A]"
      skk-hiragana-mode-string "[あ]"
      skk-katakana-mode-string "[ア]"
      skk-jisx0208-latin-mode-string "[Ａ]"
      skk-jisx0201-mode-string "[_ｱ]")

(defconst my:skk-inline-background "#272C36")

;; カーソル付近にモード切り替えを表示する
(setq skk-show-mode-show t); M-x skk-show-mode でトグル可。
(set-face-background 'skk-show-mode-inline-face my:skk-inline-background)

;; 半角カナ
(setq skk-use-jisx0201-input-method t)

;; インジケータに色を付ける
(setq skk-use-color-cursor t)
(setq skk-indicator-use-cursor-color t)

;; 注釈は利用しない
(setq skk-show-annotation nil)

;; 変換候補の表示位置
(unless (display-graphic-p)
  (setq skk-show-inline 'vertical
        skk-inline-show-face nil
        skk-inline-show-background-color my:skk-inline-background
        skk-inline-show-background-color-odd my:skk-inline-background
        skk-show-candidates-always-pop-to-buffer t))

;; 候補表示件数を2列に
(setq skk-henkan-show-candidates-rows 2)
;; 候補一覧を表示するまでの `skk-start-henkan-char' を打鍵する回数
(setq skk-show-candidates-nth-henkan-char 2)
;; 送り仮名が厳密に正しい候補を優先して表示
(setq skk-henkan-strict-okuri-precedence t)

;; 動的候補表示
(setq skk-dcomp-activate t) ; 動的補完
(setq skk-dcomp-multiple-activate t) ; 動的補完の複数候補表示
(setq skk-dcomp-multiple-rows 10) ; 動的補完の候補表示件数
;; 動的補完の複数表示群のフェイス
(set-face-attribute 'skk-dcomp-multiple-face nil
                    :foreground "White" :background my:skk-inline-background :weight 'normal)
;; 動的補完の候補群で、補完部分に使うフェイス
(set-face-attribute 'skk-dcomp-multiple-trailing-face nil
                    :foreground "dim gray" :weight 'normal)
;; 動的補完の候補群で、選択中の候補に使うフェイス
(set-face-attribute 'skk-dcomp-multiple-selected-face nil
                    :foreground "White" :background "#5E81AC" :weight 'normal)

;; 変換の学習
(require 'skk-study)

;; 複数の Emacsen を起動して個人辞書を共有する
(setq skk-share-private-jisyo t)

;; 単語登録／単語削除のたびに個人辞書を保存する
(setq skk-save-jisyo-instantly t)
