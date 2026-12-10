#!/bin/bash
# A host-check fixture: presents only for the first event, then ignores every key until quit.
echo next; read -r l; echo "fill 0 0 10 10 ff0000ff"; echo present
while true; do echo next; read -r l || exit 0; [[ "$l" == quit ]] && exit 0; done
