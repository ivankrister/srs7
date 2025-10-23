#!/bin/bash

# SRS v7 Architecture Switcher
# This script helps switch between different architecture images

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

print_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

print_header() {
    echo -e "${BLUE}[ARCH]${NC} $1"
}

show_help() {
    echo "SRS v7 Architecture Switcher"
    echo ""
    echo "Usage: $0 [command]"
    echo ""
    echo "Commands:"
    echo "  amd64     Switch to AMD64 image (for most hosting: AWS, GCP, DigitalOcean)"
    echo "  arm64     Switch to ARM64 image (for Apple Silicon, Raspberry Pi)"
    echo "  latest    Switch to latest multi-arch image (auto-detect)"
    echo "  check     Check current architecture and image"
    echo "  info      Show architecture information"
    echo "  help      Show this help message"
    echo ""
    echo "Examples:"
    echo "  $0 amd64      # Use for hosting on x86_64 servers"
    echo "  $0 arm64      # Use for Apple Silicon development"
    echo "  $0 latest     # Use multi-arch image (recommended)"
}

check_current() {
    print_header "Current System Information:"
    echo "  Local Architecture: $(uname -m)"
    echo "  Docker Architecture: $(docker version --format '{{.Server.Arch}}' 2>/dev/null || echo 'unknown')"
    
    if [ -f "docker-compose.yml" ]; then
        local current_image=$(grep "image:" docker-compose.yml | head -1 | awk '{print $2}' | sed 's/#.*//')
        echo "  Current Image: $current_image"
    else
        print_error "docker-compose.yml not found!"
        return 1
    fi
}

show_info() {
    print_header "Architecture Information:"
    echo ""
    echo "Common Hosting Platforms:"
    echo "  • AWS EC2, Lightsail       → AMD64 (x86_64)"
    echo "  • Google Cloud Platform    → AMD64 (x86_64)" 
    echo "  • DigitalOcean Droplets    → AMD64 (x86_64)"
    echo "  • Linode                   → AMD64 (x86_64)"
    echo "  • Vultr                    → AMD64 (x86_64)"
    echo "  • Hetzner Cloud            → AMD64 (x86_64)"
    echo ""
    echo "ARM64 Platforms:"
    echo "  • Apple Silicon (M1/M2)    → ARM64 (aarch64)"
    echo "  • Raspberry Pi 4/5         → ARM64 (aarch64)"
    echo "  • AWS Graviton instances   → ARM64 (aarch64)"
    echo ""
    echo "Available Images:"
    echo "  • ivankristers/srs:latest  → Multi-arch (auto-detect)"
    echo "  • ivankristers/srs:amd64   → AMD64 only"
    echo "  • ivankristers/srs:arm64   → ARM64 only"
}

switch_arch() {
    local arch=$1
    local image_tag=""
    
    case $arch in
        "amd64"|"x86_64")
            image_tag="ivankristers/srs:amd64"
            print_info "Switching to AMD64 image (for x86_64 servers)..."
            ;;
        "arm64"|"aarch64") 
            image_tag="ivankristers/srs:latest"
            print_info "Switching to ARM64 image (for Apple Silicon/ARM servers)..."
            ;;
        "latest"|"multi")
            image_tag="ivankristers/srs:latest"
            print_info "Switching to latest multi-arch image (auto-detect)..."
            ;;
        *)
            print_error "Unknown architecture: $arch"
            print_info "Supported: amd64, arm64, latest"
            return 1
            ;;
    esac

    if [ ! -f "docker-compose.yml" ]; then
        print_error "docker-compose.yml not found!"
        return 1
    fi

    # Create backup
    cp docker-compose.yml docker-compose.yml.backup
    print_info "Created backup: docker-compose.yml.backup"

    # Update the image line
    if [[ "$OSTYPE" == "darwin"* ]]; then
        # macOS sed
        sed -i '' "s|image: ivankristers/srs:.*|image: $image_tag|" docker-compose.yml
    else
        # Linux sed  
        sed -i "s|image: ivankristers/srs:.*|image: $image_tag|" docker-compose.yml
    fi

    print_info "Updated docker-compose.yml to use: $image_tag"
    
    # Show the change
    echo ""
    print_header "Updated Configuration:"
    grep -A 2 -B 2 "image: $image_tag" docker-compose.yml || true
}

# Main script logic
case "${1:-help}" in
    "amd64"|"x86_64")
        switch_arch "amd64"
        ;;
    "arm64"|"aarch64")
        switch_arch "arm64" 
        ;;
    "latest"|"multi")
        switch_arch "latest"
        ;;
    "check")
        check_current
        ;;
    "info")
        show_info
        ;;
    "help"|*)
        show_help
        ;;
esac