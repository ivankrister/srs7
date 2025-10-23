#!/bin/bash

# SRS Docker Compose Management Script

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
NC='\033[0m' # No Color

# Function to print colored output
print_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Check if Docker and Docker Compose are installed
check_dependencies() {
    if ! command -v docker &> /dev/null; then
        print_error "Docker is not installed or not in PATH"
        exit 1
    fi

    if ! docker compose version &> /dev/null && ! command -v docker-compose &> /dev/null; then
        print_error "Docker Compose is not installed or not in PATH"
        exit 1
    fi
}

# Build SRS v7 Docker image
build_srs() {
    print_info "Building SRS v7 Docker image (this may take several minutes)..."
    docker compose build --no-cache srs
    print_info "SRS v7 Docker image built successfully!"
}

# Start SRS server
start_srs() {
    print_info "Starting SRS server..."
    docker compose up -d srs
    print_info "SRS server started successfully!"
    print_info "RTMP URL: rtmp://localhost:1935/live/stream"
    print_info "HLS URL: http://localhost:8080/live/stream.m3u8"
    print_info "SRS Console: http://localhost:8080/"
}

# Start SRS with Nginx
start_with_nginx() {
    print_info "Starting SRS server with Nginx..."
    docker compose --profile nginx up -d
    print_info "SRS server and Nginx started successfully!"
    print_info "RTMP URL: rtmp://localhost:1935/live/stream"
    print_info "HLS URL (SRS): http://localhost:8080/live/stream.m3u8"
    print_info "HLS URL (Nginx): http://localhost:8081/hls/live/stream.m3u8"
    print_info "SRS Console: http://localhost:8080/"
}

# Stop services
stop_services() {
    print_info "Stopping all services..."
    docker compose down
    print_info "All services stopped successfully!"
}

# Show logs
show_logs() {
    local service=${1:-srs}
    print_info "Showing logs for $service..."
    docker compose logs -f $service
}

# Show status
show_status() {
    print_info "Service status:"
    docker compose ps
}

# Test streaming with FFmpeg
test_stream() {
    local input_file=${1:-}
    
    if [ -z "$input_file" ]; then
        print_error "Please provide an input file for testing"
        print_info "Usage: $0 test-stream <input_file>"
        print_info "Example: $0 test-stream video.mp4"
        exit 1
    fi

    if [ ! -f "$input_file" ]; then
        print_error "Input file '$input_file' does not exist"
        exit 1
    fi

    print_info "Testing stream with file: $input_file"
    print_info "Streaming to: rtmp://localhost:1935/live/stream"
    
    ffmpeg -re -i "$input_file" -c copy -f flv rtmp://localhost:1935/live/stream
}

# Test camera stream
test_camera() {
    print_info "Testing camera stream..."
    print_info "Streaming camera to: rtmp://localhost:1935/live/camera"
    
    # macOS camera test
    if [[ "$OSTYPE" == "darwin"* ]]; then
        ffmpeg -f avfoundation -framerate 30 -video_size 1280x720 -i "0" -c:v libx264 -preset fast -tune zerolatency -f flv rtmp://localhost:1935/live/camera
    else
        # Linux camera test (adjust device as needed)
        ffmpeg -f v4l2 -framerate 30 -video_size 1280x720 -i /dev/video0 -c:v libx264 -preset fast -tune zerolatency -f flv rtmp://localhost:1935/live/camera
    fi
}

# Clean up everything
cleanup() {
    print_warning "This will remove all containers, volumes, and networks created by this compose file"
    read -p "Are you sure? (y/N): " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        print_info "Cleaning up..."
        docker compose down -v --remove-orphans
        print_info "Cleanup completed!"
    else
        print_info "Cleanup cancelled"
    fi
}

# Show help
show_help() {
    echo "SRS Docker Compose Management Script"
    echo ""
    echo "Usage: $0 [command] [options]"
    echo ""
    echo "Commands:"
    echo "  build                Build SRS v7 Docker image"
    echo "  start                Start SRS server only"
    echo "  start-nginx          Start SRS server with Nginx"
    echo "  stop                 Stop all services"
    echo "  restart              Restart all services"
    echo "  logs [service]       Show logs (default: srs)"
    echo "  status               Show service status"
    echo "  test-stream <file>   Test streaming with a video file"
    echo "  test-camera          Test streaming with camera"
    echo "  cleanup              Remove all containers and volumes"
    echo "  help                 Show this help message"
    echo ""
    echo "Examples:"
    echo "  $0 build"
    echo "  $0 start"
    echo "  $0 start-nginx"
    echo "  $0 logs nginx"
    echo "  $0 test-stream video.mp4"
    echo "  $0 test-camera"
}

# Main script logic
main() {
    check_dependencies

    case "${1:-help}" in
        "build")
            build_srs
            ;;
        "start")
            start_srs
            ;;
        "start-nginx")
            start_with_nginx
            ;;
        "stop")
            stop_services
            ;;
        "restart")
            stop_services
            sleep 2
            start_srs
            ;;
        "logs")
            show_logs ${2:-srs}
            ;;
        "status")
            show_status
            ;;
        "test-stream")
            test_stream $2
            ;;
        "test-camera")
            test_camera
            ;;
        "cleanup")
            cleanup
            ;;
        "help"|*)
            show_help
            ;;
    esac
}

main "$@"