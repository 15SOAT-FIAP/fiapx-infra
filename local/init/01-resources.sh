#!/bin/bash
set -euo pipefail

# Espelha as camadas messaging/ e storage/. A conta do LocalStack é 000000000000
BUCKET=fiapx-videos-000000000000

queue_arn() {
  awslocal sqs get-queue-attributes --queue-url "$1" --attribute-names QueueArn \
    --query Attributes.QueueArn --output text
}

create_queue() {
  local name=$1 visibility=$2 max_receive=$3 dlq_url dlq_arn
  dlq_url=$(awslocal sqs create-queue --queue-name "$name-dlq" --query QueueUrl --output text)
  dlq_arn=$(queue_arn "$dlq_url")
  awslocal sqs create-queue --queue-name "$name" \
    --attributes "{\"VisibilityTimeout\":\"$visibility\",\"RedrivePolicy\":\"{\\\"deadLetterTargetArn\\\":\\\"$dlq_arn\\\",\\\"maxReceiveCount\\\":\\\"$max_receive\\\"}\"}" \
    --query QueueUrl --output text
}

UPLOADED_URL=$(create_queue fiapx-video-uploaded 900 3)
create_queue fiapx-video-status 60 5 > /dev/null

awslocal s3api create-bucket --bucket "$BUCKET"

awslocal s3api put-bucket-cors --bucket "$BUCKET" --cors-configuration '{
  "CORSRules": [{
    "AllowedMethods": ["GET", "HEAD", "PUT", "POST"],
    "AllowedOrigins": ["http://localhost:3000", "http://localhost:5173"],
    "AllowedHeaders": ["*"],
    "ExposeHeaders": ["ETag"]
  }]
}'

awslocal s3api put-bucket-notification-configuration --bucket "$BUCKET" --notification-configuration "{
  \"QueueConfigurations\": [{
    \"Id\": \"video-uploaded\",
    \"QueueArn\": \"$(queue_arn "$UPLOADED_URL")\",
    \"Events\": [\"s3:ObjectCreated:*\"],
    \"Filter\": {\"Key\": {\"FilterRules\": [{\"Name\": \"prefix\", \"Value\": \"uploads/\"}]}}
  }]
}"
