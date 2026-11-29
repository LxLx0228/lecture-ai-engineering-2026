# 第6回 解答

## 演習

- STEP 1 のツール名は `glossary_search_glossary`。
- STEP 2: `[tool call]   glossary_search_glossary({"query":"3レベル"})`
- STEP 3: `[tool call]   fetch_fetch({"max_length":2200,"raw":false,"url":"https://modelcontextprotocol.io/"})`
- STEP 4: `[tool call]   aws_aws___search_documentation({"search_phrase":"Amazon S3 versioning","topics":["general"]})`

ローカルの Qwen2.5 3B を同じ演習クライアントにつないで確認した。fetch の初回は `raw: true` が選ばれ、返った HTML だけでは本文を読めなかった。`raw: false` と取得文字数を指定するように質問を変えると、本文が返った。AWS は起動コマンドがなく、URL を設定するだけで文書検索を呼べた。

## 宿題

- **取り組んだレベル** 発展（基礎・実装も実施）
- **基礎** サーバー側で `get_lecture_summary` を公開した。用語集のみの状態でツール一覧が1件から2件に増え、`glossary_get_lecture_summary({"lecture":2})` で第2回の要点が返った。
- **実装** 第3回の `make_quiz` を公開した。第99回を指定すると、`[tool return]` に「第99回の確認問題はありません。出題できる講義回は 1、2、3、4、6 です。」と出た。失敗として打ち切る代わりに、次に指定できる回を返したので、モデルの返答にも候補が載った。

### Claude Code と Codex の設定を比べる

2026年11月30日調査。演習と同じ用語集サーバー（stdio）と AWS Knowledge MCP サーバー（Streamable HTTP）を例にした。

| 確認したこと | 演習のクライアント | Claude Code | Codex |
| --- | --- | --- | --- |
| 設定場所 | `app/mcp_servers.json` の `mcpServers` | 共有する設定はリポジトリ直下の `.mcp.json`。個人用は `~/.claude.json` | `~/.codex/config.toml` またはリポジトリの `.codex/config.toml` |
| コマンドで起動 | `command` に `uv`、`args` に `["run","python","-m","app.mcp_server"]` | `mcpServers` の各項目に `type: "stdio"`、`command`、`args` | `[mcp_servers.glossary]` に `command` と `args`。必要なら `cwd` も指定できる |
| URL で接続 | `url` を設定 | `type: "http"` と `url` を設定 | `[mcp_servers.aws]` に `url` を設定 |
| 適用範囲 | この演習クライアントの実行 | `local` は自分のそのプロジェクト、`project` はチームと共有できる設定、`user` は自分の全プロジェクト | ユーザー設定は全プロジェクト。プロジェクト設定は、その設定を置いた信頼済みプロジェクト |

一時ディレクトリ2つで Claude Code の `mcp list` を比べた。登録した方では `local` と `user` が接続済みで、`project` は承認待ちだった。もう一方に移ると `user` だけが表示された。Codex は一時的な CLI 設定で、同じ起動コマンドと URL がそれぞれ stdio と Streamable HTTP として解釈されることを確認した。プロジェクト設定を読ませたときは、未承認の状態では設定が見つかっても有効にならなかった。

両方を使うなら、まずサーバー名と起動引数をそろえておく。片方だけ接続できないときは、コマンドを書き直す前に、その設定が今いるプロジェクトで有効かを見る。特に、公開リポジトリに置く接続先と、自分の環境にだけ置く認証情報は分けたい。

- [Claude Code の公式 MCP 設定ガイド](https://code.claude.com/docs/en/mcp)
- [Codex の公式 MCP 設定ガイド](https://learn.chatgpt.com/docs/extend/mcp?surface=cli)
