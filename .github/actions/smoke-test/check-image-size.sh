#!/bin/bash

set -e

# Function to handle errors
handle_error() {
    local exit_code=$?
    local line_number=$1
    local command=$2
    echo "Error occurred at line $line_number with exit code $exit_code in command $command"
    exit $exit_code
}
trap 'handle_error $LINENO ${BASH_COMMAND%% *}' ERR

convert_gb_to_bytes() {
    local gb="$1"
    local bytes
    bytes=$(echo "scale=0; $gb * 1024^3" | bc)
    printf "%.0f\n" "$bytes"
}

# Check if bc is installed
install_bc() {
    if ! command -v bc &> /dev/null; then
        echo "bc is not installed. Installing..."
        # Install bc using apt-get (for Debian-based systems)
        sudo apt-get update
        sudo apt-get install -y bc
    fi
}

get_uncompressed_image_size() {
    local image_id="$1"

    local history
    history=$(docker image history \
        --no-trunc \
        --human=false \
        --format='{{.Size}}' \
        "$image_id") || return
    awk '{ total += $1 } END { print total + 0 }' <<< "$history"
}

check_image_size() {
    IMAGE="$1"
    THRESHOLD_IN_GB="$2"
    id_image="$3"
    # call install_bc
    install_bc

    #Read the image id of the original image, not the modified image with uid and gid
    IMAGE_ID=$(docker images -q  --filter=reference="$id_image")   
    # Sum the uncompressed layer sizes. Docker 29 reports compressed content
    # size through image inspect when using the containerd image store.
    IMAGE_SIZE=$(get_uncompressed_image_size "$IMAGE_ID")
    echo "Uncompressed size of the image $IMAGE_ID: $IMAGE_SIZE bytes"
    threshold=$(convert_gb_to_bytes "$THRESHOLD_IN_GB")
    echo -e "\nThreshold is $threshold bytes ie $THRESHOLD_IN_GB GB"
    # Check if the image size is above the threshold
    echo -e "\n🧪 Checking image size of $IMAGE :"
    if [ "$IMAGE_SIZE" -gt "$threshold" ]; then
        echo -e "\nImage size exceeds the threshold of $THRESHOLD_IN_GB gb"
        echo -e "\n❌ Image size check failed."
        exit 1;
    else
        echo -e "\n✅  Passed!"
    fi
}
