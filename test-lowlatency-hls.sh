#!/bin/bash

# SRS Low-Latency HLS Test Script
# This script helps test and validate your low-latency HLS configuration

echo "🚀 SRS Low-Latency HLS Test Script"
echo "=================================="

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Function to print colored output
print_status() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Check if SRS is running
check_srs_status() {
    print_status "Checking SRS status..."
    
    if curl -s http://localhost:1985/api/v1/summaries > /dev/null 2>&1; then
        print_success "SRS is running and API is accessible"
        return 0
    else
        print_error "SRS is not running or API is not accessible"
        return 1
    fi
}

# Check HLS configuration
check_hls_config() {
    print_status "Checking HLS configuration..."
    
    # Check if HLS directory exists
    if [ -d "./objs/nginx/html" ]; then
        print_success "HLS output directory exists"
    else
        print_warning "HLS output directory not found. Creating..."
        mkdir -p ./objs/nginx/html/live
    fi
}

# Start test stream
start_test_stream() {
    print_status "Starting test stream with optimal low-latency settings..."
    
    # Check if ffmpeg is available
    if ! command -v ffmpeg &> /dev/null; then
        print_error "FFmpeg not found. Please install FFmpeg first."
        return 1
    fi
    
    print_status "Starting FFmpeg with low-latency GOP settings..."
    echo "Command: ffmpeg -f lavfi -i testsrc2=size=640x480:rate=30 -f lavfi -i sine=frequency=1000:sample_rate=44100 -c:v libx264 -preset ultrafast -tune zerolatency -profile:v baseline -g 30 -keyint_min 30 -c:a aac -b:a 128k -f flv rtmp://localhost/live/test"
    
    # Start FFmpeg in background
    nohup ffmpeg -f lavfi -i testsrc2=size=640x480:rate=30 -f lavfi -i sine=frequency=1000:sample_rate=44100 \
        -c:v libx264 -preset ultrafast -tune zerolatency -profile:v baseline \
        -g 30 -keyint_min 30 -c:a aac -b:a 128k -f flv rtmp://localhost/live/test > ffmpeg.log 2>&1 &
    
    FFMPEG_PID=$!
    echo $FFMPEG_PID > ffmpeg.pid
    
    print_success "Test stream started (PID: $FFMPEG_PID)"
    print_status "Waiting for HLS segments to be generated..."
}

# Monitor HLS segments
monitor_hls_segments() {
    print_status "Monitoring HLS segment generation..."
    
    TIMEOUT=30
    COUNTER=0
    
    while [ $COUNTER -lt $TIMEOUT ]; do
        if [ -f "./objs/nginx/html/live/test.m3u8" ]; then
            print_success "HLS playlist generated!"
            
            # Show playlist content
            echo ""
            echo "📋 Current HLS Playlist:"
            echo "======================="
            cat ./objs/nginx/html/live/test.m3u8
            echo ""
            
            # Count segments
            SEGMENT_COUNT=$(ls -1 ./objs/nginx/html/live/test-*.m4s 2>/dev/null | wc -l)
            print_status "Current segment count: $SEGMENT_COUNT"
            
            # Check segment duration (approximate)
            if [ -f "./objs/nginx/html/live/test.m3u8" ]; then
                AVG_DURATION=$(grep "EXTINF:" ./objs/nginx/html/live/test.m3u8 | sed 's/.*EXTINF://' | sed 's/,.*//' | awk '{sum+=$1; count++} END {if(count>0) print sum/count; else print 0}')
                print_status "Average segment duration: ${AVG_DURATION}s"
                
                if (( $(echo "$AVG_DURATION < 2.0" | bc -l) )); then
                    print_success "✅ Segment duration is optimal for low latency"
                else
                    print_warning "⚠️ Segment duration might be higher than expected"
                fi
            fi
            
            break
        fi
        
        sleep 1
        COUNTER=$((COUNTER + 1))
        echo -n "."
    done
    
    if [ $COUNTER -eq $TIMEOUT ]; then
        print_error "HLS segments not generated within $TIMEOUT seconds"
        return 1
    fi
}

# Calculate estimated latency
calculate_latency() {
    print_status "Calculating estimated HLS latency..."
    
    if [ -f "./objs/nginx/html/live/test.m3u8" ]; then
        # Get target duration from playlist
        TARGET_DURATION=$(grep "EXT-X-TARGETDURATION:" ./objs/nginx/html/live/test.m3u8 | sed 's/.*://')
        
        # Count segments in playlist
        SEGMENT_COUNT=$(grep -c "EXTINF:" ./objs/nginx/html/live/test.m3u8)
        
        # Calculate approximate latency
        # Latency ≈ (segment_count * segment_duration) + 1-2 segments buffer
        ESTIMATED_LATENCY=$(echo "$TARGET_DURATION * ($SEGMENT_COUNT + 1.5)" | bc -l)
        
        echo ""
        echo "📊 Latency Analysis:"
        echo "==================="
        echo "Target Duration: ${TARGET_DURATION}s"
        echo "Segments in Playlist: $SEGMENT_COUNT"
        echo "Estimated Latency: ${ESTIMATED_LATENCY}s"
        echo ""
        
        if (( $(echo "$ESTIMATED_LATENCY < 10.0" | bc -l) )); then
            print_success "✅ Excellent latency for HLS!"
        elif (( $(echo "$ESTIMATED_LATENCY < 15.0" | bc -l) )); then
            print_success "✅ Good latency for HLS"
        else
            print_warning "⚠️ Latency is higher than optimal"
        fi
    fi
}

# Provide test URLs
show_test_urls() {
    echo ""
    echo "🔗 Test URLs:"
    echo "============"
    echo "HLS Playlist: http://localhost:8080/live/test.m3u8"
    echo "SRS Player: http://localhost:8080/players/srs_player.html?stream=test.m3u8"
    echo "SRS Console: http://localhost:8080/console/"
    echo ""
    echo "📱 Test with players:"
    echo "- Web: Use hls.js with low-latency settings"
    echo "- Mobile: VLC, ffplay, or native HLS players"
    echo "- Command line: ffplay http://localhost:8080/live/test.m3u8"
    echo ""
}

# Cleanup function
cleanup() {
    print_status "Cleaning up..."
    
    if [ -f "ffmpeg.pid" ]; then
        FFMPEG_PID=$(cat ffmpeg.pid)
        if kill -0 $FFMPEG_PID 2>/dev/null; then
            kill $FFMPEG_PID
            print_status "Stopped FFmpeg (PID: $FFMPEG_PID)"
        fi
        rm -f ffmpeg.pid
    fi
    
    # Clean up test files (optional)
    read -p "Do you want to clean up test HLS files? (y/n): " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        rm -f ./objs/nginx/html/live/test*
        print_status "Test files cleaned up"
    fi
}

# Main execution
main() {
    echo "Starting low-latency HLS validation..."
    echo ""
    
    # Check prerequisites
    if ! check_srs_status; then
        print_error "Please start SRS first with: ./objs/srs -c conf/srs.conf"
        exit 1
    fi
    
    check_hls_config
    
    # Set up cleanup trap
    trap cleanup EXIT
    
    start_test_stream
    sleep 5  # Give time for stream to start
    
    monitor_hls_segments
    
    if [ $? -eq 0 ]; then
        calculate_latency
        show_test_urls
        
        echo ""
        print_status "Test completed successfully!"
        print_status "Press Ctrl+C to stop the test stream and cleanup"
        
        # Keep running until interrupted
        while true; do
            sleep 1
        done
    fi
}

# Handle script arguments
case "${1:-}" in
    "cleanup")
        cleanup
        ;;
    *)
        main
        ;;
esac