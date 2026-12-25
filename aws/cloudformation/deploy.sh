#!/usr/bin/env bash
set -euo pipefail
for v in ARTIFACT_BUCKET STORE_SIGNING_SECRET_ARN REVIEWER_POOL_ID REVIEWER_APP_CLIENT_ID ALLOWED_ORIGIN AWS_REGION SHOPIFY_SECRET_ARN SHOPIFY_ALLOWED_SHOPS; do [[ -n ${!v:-} ]] || { echo "Missing $v"; exit 1; }; done
cd "$(dirname "$0")"
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
for f in app worker shopify_webhook evidence_ai; do
 python3 -m zipfile -c "$tmp/$f.zip" "$f.py"
 hash=$(python3 -c 'import hashlib,sys;print(hashlib.sha256(open(sys.argv[1],"rb").read()).hexdigest())' "$tmp/$f.zip")
 key="maisonproof/$hash/$f.zip"; aws s3 cp "$tmp/$f.zip" "s3://$ARTIFACT_BUCKET/$key" --region "$AWS_REGION"; printf -v "${f}_key" '%s' "$key"
done
aws cloudformation deploy --region "$AWS_REGION" --stack-name "${STACK_NAME:-maisonproof-pilot}" --template-file production.yaml --capabilities CAPABILITY_IAM --parameter-overrides ArtifactBucket="$ARTIFACT_BUCKET" ApiArtifactKey="$app_key" WorkerArtifactKey="$worker_key" ShopifyArtifactKey="$shopify_webhook_key" EvidenceAiArtifactKey="$evidence_ai_key" StoreSigningSecretArn="$STORE_SIGNING_SECRET_ARN" ReviewerUserPoolId="$REVIEWER_POOL_ID" ReviewerAppClientId="$REVIEWER_APP_CLIENT_ID" AllowedOrigin="$ALLOWED_ORIGIN" ShopifySecretArn="$SHOPIFY_SECRET_ARN" ShopifyAllowedShops="$SHOPIFY_ALLOWED_SHOPS" EnableBedrock="${ENABLE_BEDROCK:-true}" ApiConcurrency="${API_CONCURRENCY:-20}" ShopifyConcurrency="${SHOPIFY_CONCURRENCY:-10}" WorkerConcurrency="${WORKER_CONCURRENCY:-5}" AiConcurrency="${AI_CONCURRENCY:-2}" ApiRate="${API_RATE:-15}" ApiBurst="${API_BURST:-30}" AlarmEmail="${ALARM_EMAIL:-}"
