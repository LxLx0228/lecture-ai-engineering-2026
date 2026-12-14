# 第7回 解答

## 演習

講座用の Student ロールで us-east-1 にデプロイした。CloudFront の画面と設定ファイルの取得はどちらも HTTP 200。ログインは Cognito の SRP 認証を使い、取得した ID トークンで画面と同じ API を呼んだ。

- STEP 3　`Plan: 36 to add, 0 to change, 0 to destroy.`
- STEP 4　`Apply complete! Resources: 36 added, 0 changed, 0 destroyed.`
- cloudfront_distribution_id　`EWOF2NSC9LNQ1`
- STEP 5　ログイン前の curl は `HTTP/2 401`、ログイン後の POST は HTTP 200。

### Lambda の作成計画

```text
  # aws_lambda_function.chat will be created
  + resource "aws_lambda_function" "chat" {
      + architectures                  = (known after apply)
      + arn                            = (known after apply)
      + code_sha256                    = (known after apply)
      + filename                       = "./.build/chat_lambda.zip"
      + function_name                  = "simplechat-chat"
      + handler                        = "index.lambda_handler"
      + id                             = (known after apply)
      + invoke_arn                     = (known after apply)
      + last_modified                  = (known after apply)
      + memory_size                    = 128
      + package_type                   = "Zip"
      + publish                        = false
      + qualified_arn                  = (known after apply)
      + qualified_invoke_arn           = (known after apply)
      + region                         = "us-east-1"
      + reserved_concurrent_executions = -1
      + response_streaming_invoke_arn  = (known after apply)
      + role                           = (known after apply)
      + runtime                        = "python3.14"
      + signing_job_arn                = (known after apply)
      + signing_profile_version_arn    = (known after apply)
      + skip_destroy                   = false
      + source_code_hash               = "brxEawySDbKyPxuBaYHMWxOTTst568fAsfmeVyulcu0="
      + source_code_size               = (known after apply)
      + tags_all                       = {
          + "Environment" = "Dev"
          + "ManagedBy"   = "Terraform"
          + "Project"     = "simplechat"
        }
      + timeout                        = 30
      + version                        = (known after apply)

      + environment {
          + variables = {
              + "MODEL_ID"                = "us.amazon.nova-lite-v1:0"
              + "SHARED_BEDROCK_ROLE_ARN" = "arn:aws:iam::<ACCOUNT_ID>:role/simplechat-shared-bedrock"
            }
        }

      + ephemeral_storage (known after apply)

      + logging_config (known after apply)

      + tracing_config (known after apply)
    }
```

### 最初のリクエストの CloudWatch Logs（2026年12月14日、日本時間）

```text
16:30:54 Using model: us.amazon.nova-lite-v1:0
16:30:55 Bedrock response: {"output": {"message": {"content": [{"text": "AWS Lambdaは、サーバーレスコンピューティングサービスで、コードを実行する際にサーバーを管理する必要がないことを特徴としています。"}], "role": "assistant"}}, "stopReason": "end_turn", "usage": {"inputTokens": 16, "outputTokens": 33, "totalTokens": 49, "cacheReadInputTokenCount": 0, "cacheWriteInputTokenCount": 0}}
16:30:55 REPORT RequestId: 091e9da8-8d17-4e97-8756-b2e16a55cee4	Duration: 2473.31 ms	Billed Duration: 2799 ms	Memory Size: 128 MB	Max Memory Used: 90 MB	Init Duration: 325.21 ms
```

## 宿題

発展1まで。モデル間で比較する質問は「AWS Lambda の役割を日本語で一文で教えてください。」に固定し、初回は会話履歴を空にした。

### 基礎

画面の URL を知っていればログイン画面を開ける。配信元の S3 はパブリックアクセスを遮断し、CloudFront が OAC 経由で読む。Cognito は管理者によるユーザー作成だけを許可しており、招待した1人だけがログインできる。

Terraform の state で配信先の aws_cloudfront_distribution.website、認証用の aws_cognito_user_pool.chatbot、API の aws_api_gateway_method.chat_post を確認した。認証なしで通る OPTIONS はブラウザの事前確認用。POST は API Gateway がトークンを確認し、通ったときだけ aws_lambda_function.chat から Bedrock を呼ぶ。認証前の401に対応する実行記録が CloudWatch Logs に増えなかったのも、この順序なら説明できる。

初回は16時30分54秒に Nova Lite を呼び、入力16、出力33トークン。Lambda の実行時間は2473.31 ms。月に100人が1日10回、20日間、同じ長さの質問をすると仮定した。[米国東部の料金表](https://pricing.us-east-1.amazonaws.com/offers/v1.0/aws/AmazonBedrock/current/us-east-1/index.json)で Nova Lite の通常推論は1,000トークン当たり入力0.00006ドル、出力0.00024ドルだった。

月の推論費は 20,000 × (16 × 0.00006 + 33 × 0.00024) ÷ 1,000 = **0.1776ドル**。このうち0.1584ドルが出力分になる。履歴を付けた長い会話や、配信・認証・ログ等の料金はこの試算の範囲外。

### 実装

変えたのは model_id だけ。Terraform の変数を一度だけ上書きして Nova Micro に替えた。plan は `Plan: 0 to add, 1 to change, 0 to destroy.` で、aws_lambda_function.chat の環境変数 MODEL_ID がその場で更新された。

| 日本時間 | モデル | 入力 / 出力トークン | Lambda実行時間 | 回答の要点 |
| --- | --- | --- | --- | --- |
| 16:30:54 | Nova Lite | 16 / 33 | 2473.31 ms | サーバー管理の手間を省ける |
| 16:32:01 | Nova Micro | 16 / 47 | 2593.14 ms | イベント駆動、開発負荷の軽減、自動スケーリング |
| 16:33:08 | Nova Lite に復元 | 16 / 30 | 2499.34 ms | イベントに応答してコードを実行する |

上書きを外すと、同じ1件だけが更新対象になった。適用後にもう一度質問し、HTTP 200 とログの `Using model: us.amazon.nova-lite-v1:0` を確認した。

Micro の回答には「自動スケーリング」が加わった。復元後の Lite も初回と表現が違う。今回の3回はすべて初期化が発生しており、回答の長さも違うので、この計測だけでモデルの速度に順位は付けられない。

### 発展1　Gemini に切り替えて会話の続きを試す

実装までの環境は一度片付けたので、同じ構成を作り直した。ログイン前の POST は 401、Cognito で認証すると 200。Nova Lite は「イベントに応じてコードを実行する」と答えた。続けて手元から Gemini に同じ質問を1件送ると HTTP 200、合計41トークンだった。

一度つまずいたのは、履歴を付けて手元から試そうとしたときだ。Student ロールで Secrets Manager の `GetSecretValue` を呼ぶと `AccessDeniedException` が返った。この時点ではまだ Gemini に届いていない。キーそのものは先のリクエストで使えたので、再発行はせず、実際に API を呼ぶ Lambda の実行ロールに、このシークレット1件の読み取りだけを許可した。キーは AWS CLI で登録し、Terraform と Lambda の環境変数には ARN だけを渡した。

Bedrock の呼び出しを外し、`gemini-3.5-flash-lite:generateContent` に HTTPS で POST した。認証には `x-goog-api-key` を使う。画面に返す履歴は従来の `user / assistant` のままにし、送信時だけ `assistant` を `model` に置き換えて `contents[].parts[].text` に本文を入れた。回答は `candidates[0].content.parts` の本文、使用量は `usageMetadata` から読んだ。

切り替え時の plan は `1 to add, 1 to change, 1 to destroy`。読み取り権限の追加、Lambda のコードと環境変数の更新、Bedrock 用のポリシーの削除だった。

| 日本時間 | 質問 | HTTP | 入力 / 出力トークン | Lambda実行時間 |
| --- | --- | --- | --- | --- |
| 16:47:03 | AWS Lambda の役割を日本語で一文で教えてください。 | 200 | 14 / 27 | 2791.19 ms |
| 16:47:10 | どんな時に起動するか一例だけ挙げて。 | 200 | 53 / 43 | 603.40 ms |

最初の回答は「サーバーの管理やプロビジョニングを行うことなく、コードを実行できる」という説明だった。次はあえて Lambda という単語を入れずに聞いた。S3 に画像をアップロードしたときにサムネイルを作る例が返り、返却された履歴も `user → assistant → user → assistant` の順だった。質問自体は短くなったのに、履歴を含めると入力が14から53トークンに増えた。月額を見積もるなら、初回の質問だけでなく何往復するかも条件に入れたい。

確認後、変更した `index.py` と `lambda.tf` を元に戻し、モデル名の上書きも外した。再度の plan は追加1・更新1・削除1で、今度は Secrets Manager の読み取り権限が外れて Bedrock 用のポリシーが戻った。適用後に同じ質問で HTTP 200、16:48:08 のログで `Using model: us.amazon.nova-lite-v1:0` を確認した。

### 検証方法とAIの利用範囲

Gemini への接続部分と IAM ポリシーの変更、コマンドの実行、認証付きリクエストの作成、ログの集計と記録に Codex を使った。実測の根拠は Terraform の差分、HTTP ステータス、CloudWatch のモデル名・usage・REPORT。ブラウザ上での手入力による確認は行っていない。認証、招待制、S3の公開制限、Lambdaの初期設定は、AWSに接続せず再検査できるよう Terraform のテストにも残した。

## 片付け

### 基礎・実装の環境

12月14日、提出後に片付け済み。モデルを戻した時点の plan は差分なし。続けて `terraform plan -destroy` で削除対象が作成時と同じ36件であることを確かめ、その計画を apply した。

```text
Plan: 0 to add, 0 to change, 36 to destroy.
Apply complete! Resources: 0 added, 0 changed, 36 destroyed.
バケット simplechat-tfstate-<ACCOUNT_ID>-us-east-1 を削除しました。
```

state が空になった後も、保存先の S3 には過去のバージョンが16件、削除マーカーが9件残った。Mac の Bash では削除スクリプト内のクエリが波括弧の位置で分割されたため、`bash +B` で展開を止めて再実行した。最後に AWS CLI で S3、CloudFront、Cognito、API Gateway、Lambda と該当のロググループが残っていないことを確認した。

### 発展1で作り直した環境

12月14日、再提出後に片付けた。Nova Lite に戻した後の plan は差分なし。削除計画の36件が作成時の一覧と一致したので適用した（`Apply complete! Resources: 0 added, 0 changed, 36 destroyed.`）。

Terraform の管理外に置いた Gemini 用のシークレットは別途削除し、`DescribeSecret` が `ResourceNotFoundException` を返すことを確認した。最後に `terraform state list` が空であることを確かめ、state とロックファイルの履歴だけが残った S3 バケットを削除した。
