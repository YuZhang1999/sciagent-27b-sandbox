#!/bin/bash
# entrypoint.sh — image entry point for sciagent-27b.
#
#   docker run --gpus all -it <image>                 -> interactive bash, environment activated
#   docker run --gpus all <image> sciflow run "..."   -> run the agent on a task
#   docker run --gpus all <image> sciflow doctor      -> environment self-check
#   docker run --gpus all <image> bash verify.sh ...  -> any other command
source /opt/sciagent/activate.sh >/dev/null 2>&1 || true
if [ "$#" -eq 0 ]; then
    exec /bin/bash -l
fi
exec "$@"
