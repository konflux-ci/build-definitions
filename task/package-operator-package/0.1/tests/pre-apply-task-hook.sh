#!/bin/bash

# This script is called before applying the task to set up required resources
TASK_COPY="$1"
TEST_NS="$2"

# Kind registry TLS is not reliably trusted via the mounted trusted-ca bundle
# under deploy-local CI. Opt the task into insecure registry mode for tests only.
yq -i '
  .spec.stepTemplate.env = (.spec.stepTemplate.env // []) + [
    {"name": "INSECURE_REGISTRY", "value": "true"}
  ]
' "$TASK_COPY"

echo "Pre-requirements setup complete"
