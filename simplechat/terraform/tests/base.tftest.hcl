mock_provider "aws" {
  mock_data "aws_iam_policy_document" {
    defaults = { json = "{\"Version\":\"2012-10-17\",\"Statement\":[]}" }
  }
}
variables {
  allowed_emails = ["tester@example.invalid"]
}
run "basic" {
  command = plan
  assert {
    condition = aws_api_gateway_method.chat_post.authorization == "COGNITO_USER_POOLS" && alltrue([
      for method in aws_api_gateway_method.options : method.authorization == "NONE"
    ])
    error_message = "Check the POST and OPTIONS authorization methods."
  }
  assert {
    condition     = aws_cognito_user_pool.chatbot.admin_create_user_config[0].allow_admin_create_user_only && length(aws_cognito_user.allowed) == 1
    error_message = "Expected one invited user and no self-registration."
  }
  assert {
    condition     = aws_lambda_function.chat.environment[0].variables["MODEL_ID"] == "us.amazon.nova-lite-v1:0" && aws_lambda_function.chat.timeout == 30 && aws_lambda_function.chat.memory_size == 128
    error_message = "Check the model and Lambda settings."
  }
  assert {
    condition     = aws_s3_bucket_public_access_block.website.block_public_acls && aws_s3_bucket_public_access_block.website.block_public_policy && aws_s3_bucket_public_access_block.website.restrict_public_buckets && aws_s3_bucket_public_access_block.website.ignore_public_acls
    error_message = "Check the four S3 public access settings."
  }
}
