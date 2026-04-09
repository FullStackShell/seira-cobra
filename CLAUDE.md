# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

seira-cobraは、Go の spf13/pflag + spf13/cobra を Bash に移植した CLI フレームワーク。seiraバンドラー（`~/Git/seira`）のライブラリ（`type: "library"`）として動作する。seira-oop（`~/Git/seira-oop`）と同様のアーキテクチャ。

**Bash 4.3+** が必須（nameref `declare -n` を使用）。

## Testing

```bash
# 全テスト実行
for f in tests/test_*.sh; do bash "$f"; done

# 個別テスト
bash tests/test_pflag.sh
bash tests/test_cobra.sh
```

## Architecture

### データストレージ

2つのグローバル連想配列で全状態を管理:

- `_SEIRA_PFLAG` — フラグセット・フラグ定義・パース結果・位置引数
- `_SEIRA_COBRA` — コマンド定義・親子関係・実行関数

### pflag (`lib/pflag/`)

フラグ解析エンジン。名前空間: `pflag::`

- `core.sh` — グローバル変数、`pflag::new`（フラグセット作成）
- `define.sh` — `pflag::string`, `pflag::bool`, `pflag::int`, `pflag::string_array`, `pflag::mark_required`, `pflag::mark_hidden`
- `parse.sh` — `pflag::parse`（引数解析）、`pflag::_set_value`（型バリデーション）、`pflag::_resolve_long/short`
- `accessor.sh` — `pflag::get`, `pflag::set`, `pflag::lookup`, `pflag::changed`, `pflag::args`, `pflag::arg`, `pflag::narg`
- `usage.sh` — `pflag::usages`（ヘルプテキスト生成）

`_SEIRA_PFLAG` キー命名規則:
- `flagset:<name>` — 存在フラグ
- `flag:<fs>:<name>:type|short|default|value|usage|changed|hidden|required` — フラグメタデータ
- `short:<fs>:<char>` — 短縮名→フラグ名の逆引き
- `arg:<fs>:<index>`, `args_count:<fs>` — 位置引数

### cobra (`lib/cobra/`)

コマンドフレームワーク。名前空間: `cobra::`

- `core.sh` — グローバル変数、`cobra::command`（コマンド作成、pflagのフラグセット2つを自動生成）
- `command.sh` — `cobra::set`, `cobra::add_command`, `cobra::flags`, `cobra::persistent_flags`, `cobra::name`, `cobra::command_path`, `cobra::root`, `cobra::has_subcommands`
- `execute.sh` — `cobra::execute`（コマンド探索→フラグマージ→パース→ハンドラ呼び出し）
- `help.sh` — `cobra::_print_help`, `cobra::_print_usage`, `cobra::help`

`_SEIRA_COBRA` キー命名規則:
- `cmd:<id>` — 存在フラグ
- `cmd:<id>:use|short|long|run|run_e|children|parent|aliases` — コマンドメタデータ

各コマンドは2つのpflagフラグセットを持つ:
- `_cobra_flags_<id>` — ローカルフラグ
- `_cobra_pflags_<id>` — 永続フラグ（子コマンドに継承）

### 実行フロー

`cobra::execute` の処理:
1. `--help` フラグを root の永続フラグに自動注入
2. `cobra::_traverse` で引数からサブコマンドを探索
3. `cobra::_merge_flags` で祖先の永続フラグ＋ローカルフラグを一時フラグセットにマージ
4. `pflag::parse` でマージ済みフラグセットに対してパース
5. `cobra::_writeback` でパース結果を元のフラグセットに書き戻し
6. `run` または `run_e` ハンドラを呼び出し（未定義ならヘルプ表示）

## Key Design Decisions

- nameref を使う関数（`pflag::get` 等）のローカル変数は全て `_pflag_` / `_cobra_` プレフィクスを付け、呼び出し元変数との名前衝突を回避
- 内部関数は `pflag::_` / `cobra::_` プレフィクス
- `main.sh` は `BASH_SOURCE` ベースの絶対パスで source（seira バンドラー外での直接利用にも対応）

## Related Projects

- seiraフレームワーク: `~/Git/seira`（Go製のシェルスクリプトバンドラー）
- seira-oop: `~/Git/seira-oop`（Bash OOPライブラリ、同様のアーキテクチャ）
