variable "github_sub" { type = string }

data "aws_iam_openid_connect_provider" "github" {
  url            = "https://token.actions.githubusercontent.com"
}
resource "aws_iam_role" "github" {
  name = "cloudcart-github-role"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Action    = "sts:AssumeRoleWithWebIdentity"
      Principal = { Federated = data.aws_iam_openid_connect_provider.github.arn }
      Condition = { StringEquals = {
        "token.actions.githubusercontent.com:aud" = "sts.amazonaws.com"
        "token.actions.githubusercontent.com:sub" = var.github_sub
      } }
    }]
  })
}
data "aws_caller_identity" "me" {}
resource "aws_iam_role_policy" "github" {
  role = aws_iam_role.github.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      { Effect = "Allow", Action = ["ecr:GetAuthorizationToken", "ssm:GetCommandInvocation"], Resource = "*" },
      { Effect = "Allow", Action = ["ecr:BatchCheckLayerAvailability", "ecr:InitiateLayerUpload", "ecr:UploadLayerPart", "ecr:CompleteLayerUpload", "ecr:PutImage", "ecr:BatchGetImage"], Resource = [for r in aws_ecr_repository.repo : r.arn] },
      { Effect = "Allow", Action = "ssm:SendCommand", Resource = [
        "arn:aws:ec2:us-east-1:${data.aws_caller_identity.me.account_id}:instance/${aws_instance.app.id}",
        "arn:aws:ssm:us-east-1::document/AWS-RunShellScript"] }
    ]
  })
}
output "github_role" { value = aws_iam_role.github.arn }
