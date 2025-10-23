# SRS v7 Docker Setup

Simple Real-time Server (SRS) v7 Docker setup using pre-built Docker Hub image with optimized configuration for low-latency streaming.

## 🚀 **Ready to Use - No Building Required!**

This setup uses the pre-built SRS v7.0.102 image from Docker Hub: **`ivankristers/srs:latest`**

✅ **No compilation needed** - Just start streaming!  
✅ **Optimized for low latency** - 1-second HLS fragments  
✅ **Full SRS v7 features** - WebRTC, HTTPS, GB28181, SRT support

## Quick Start

1. **Start SRS v7 server:**
   ```bash
   ./manage.sh start
   ```
   *The image will be automatically pulled from Docker Hub on first run*

2. **Access SRS:**
   - 🖥️ **SRS Console**: http://localhost:8080/
   - 📡 **HTTP API**: http://localhost:1985/api/v1/summaries

3. **Stream to SRS:**
   - 📺 **RTMP Input**: `rtmp://localhost:1935/live/stream`
   - 🎬 **HLS Output**: `http://localhost:8080/live/stream.m3u8`
   - ⚡ **Ultra-low latency**: ~1-3 seconds end-to-end delay

## Configuration

The setup uses the HLS realtime configuration with the following key settings:

- **HLS Fragment Duration:** 2 seconds (for low latency)
- **HLS Window:** 10 fragments
- **RTMP Port:** 1935
- **HTTP API Port:** 1985
- **HTTP/HLS Port:** 8080
- **WebRTC UDP Ports:** 8000, 10080

## Usage

### Streaming

1. **Push stream using FFmpeg:**
   ```bash
   ffmpeg -re -i your_video.mp4 -c copy -f flv rtmp://localhost:1935/live/stream
   ```

2. **Push stream using OBS:**
   - Server: `rtmp://localhost:1935/live`
   - Stream Key: `stream` (or any name you prefer)

### Playback

1. **RTMP Playback:**
   ```
   rtmp://localhost:1935/live/stream
   ```

2. **HLS Playback:**
   ```
   http://localhost:8080/live/stream.m3u8
   ```

3. **HLS via Nginx (if using nginx profile):**
   ```
   http://localhost:8081/hls/live/stream.m3u8
   ```

4. **Web Player Test:**
   Open `http://localhost:8080/` in your browser to access SRS console

## Directory Structure

```
.
├── docker-compose.yml          # Main Docker Compose configuration
├── conf/
│   └── hls.realtime.conf      # SRS HLS realtime configuration
├── nginx/
│   └── nginx.conf             # Nginx configuration for HLS serving
├── logs/                      # SRS logs (mounted volume)
└── hls/                       # HLS output files (mounted volume)
```

## Environment Variables

The following environment variables are configured for Docker:

- `SRS_DAEMON=off` - Disable daemon mode for Docker
- `SRS_IN_DOCKER=on` - Enable Docker-specific behaviors  
- `SRS_SRS_LOG_TANK=console` - Output logs to console

## Ports

| Port | Protocol | Service | Description |
|------|----------|---------|-------------|
| 1935 | TCP | SRS | RTMP streaming |
| 1985 | TCP | SRS | HTTP API |
| 8080 | TCP | SRS | HTTP server & HLS |
| 8081 | TCP | Nginx | Alternative HLS server |
| 8000 | UDP | SRS | WebRTC |
| 10080 | UDP | SRS | WebRTC |
| 5060 | TCP | SRS | SIP (optional) |
| 9000 | TCP | SRS | GB28181 (optional) |

## Features

- **Low Latency HLS:** 2-second fragments for minimal delay
- **RTMP Input:** Standard RTMP streaming support
- **HTTP API:** RESTful API for server management
- **WebRTC:** Real-time communication support
- **Cross-Origin Support:** CORS headers for web players
- **Log Persistence:** Logs saved to host filesystem
- **HLS File Persistence:** HLS segments saved to host filesystem

## Customization

### Modify SRS Configuration

Edit `conf/hls.realtime.conf` to customize SRS behavior:

```conf
# Example: Change HLS fragment duration to 1 second
vhost __defaultVhost__ {
    hls {
        enabled         on;
        hls_fragment    1;
        hls_window      5;
    }
}
```

### Add Additional Vhosts

```conf
vhost yourdomain.com {
    hls {
        enabled         on;
        hls_fragment    2;
        hls_window      10;
    }
}
```

## Troubleshooting

1. **Check SRS logs:**
   ```bash
   docker-compose logs srs
   ```

2. **Check if ports are available:**
   ```bash
   netstat -tulpn | grep :1935
   ```

3. **Test RTMP connection:**
   ```bash
   ffplay rtmp://localhost:1935/live/stream
   ```

4. **Test HLS playback:**
   ```bash
   curl http://localhost:8080/live/stream.m3u8
   ```

## Advanced Usage

### Enable Additional SRS Features

You can extend the configuration by adding more features to `conf/hls.realtime.conf`:

```conf
# Add DVR recording
vhost __defaultVhost__ {
    dvr {
        enabled         on;
        dvr_path        ./objs/nginx/html/[app]/[stream].[timestamp].flv;
        dvr_plan        segment;
    }
    
    hls {
        enabled         on;
        hls_fragment    2;
        hls_window      10;
    }
}
```

### Scale with Multiple Instances

Use Docker Compose scaling:

```bash
docker-compose up -d --scale srs=3
```

Note: You'll need to configure a load balancer for multiple instances.

## References

- [SRS Official Documentation](https://ossrs.io/)
- [SRS Docker Hub](https://hub.docker.com/r/ossrs/srs)
- [SRS HLS Configuration](https://ossrs.net/lts/en-us/docs/v6/doc/delivery-hls)