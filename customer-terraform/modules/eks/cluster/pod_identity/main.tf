resource "aws_iam_role" "iam_role" {
  name               = var.service_account
  assume_role_policy = data.aws_iam_policy_document.assume_role.json
}

resource "aws_iam_policy" "policy" {
  name        = var.service_account
  path        = "/"
  description = "for pod identity"
  policy = jsonencode({
    Version   = "2012-10-17"
    Statement = var.statement
  })
}

resource "aws_iam_role_policy_attachment" "attachment" {
  policy_arn = aws_iam_policy.policy.arn
  role       = aws_iam_role.iam_role.name
}

resource "aws_eks_pod_identity_association" "association" {
  for_each        = var.clusters
  cluster_name    = each.value.cluster_name
  namespace       = var.namespace
  service_account = var.service_account
  role_arn        = aws_iam_role.iam_role.arn
}