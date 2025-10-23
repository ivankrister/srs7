# Multi-stage build for SRS v7
FROM ubuntu:22.04 as builder

# Set environment variables to avoid interactive prompts
ENV DEBIAN_FRONTEND=noninteractive
ENV TZ=UTC

# Install build dependencies
RUN apt-get update && apt-get install -y \
    build-essential \
    git \
    cmake \
    pkg-config \
    libssl-dev \
    libsrtp2-dev \
    libopus-dev \
    curl \
    wget \
    unzip \
    autoconf \
    automake \
    libtool \
    yasm \
    nasm \
    tclsh \
    && rm -rf /var/lib/apt/lists/*

# Set work directory
WORKDIR /tmp

# Clone SRS source code and checkout develop branch (SRS v7)
RUN git clone -b develop https://github.com/ossrs/srs.git srs

WORKDIR /tmp/srs

# Confirm we're on the develop branch with v7 code
RUN git branch -v && \
    echo "Using SRS version: $(git describe --tags --always)" && \
    echo "Branch: $(git branch --show-current)"

# Configure and build SRS v7 from develop branch (trunk directory)
WORKDIR /tmp/srs/trunk
RUN echo "Available files in trunk:" && ls -la && \
    echo "Checking configure options..." && \
    ./configure --help | head -50 && \
    echo "Configuring SRS v7..." && \
    ./configure --rtc --https --gb28181 && \
    echo "Building SRS v7..." && \
    make -j$(nproc) && \
    echo "Build completed, checking binary..." && \
    ls -la objs/

# Runtime stage
FROM ubuntu:22.04

# Set environment variables
ENV DEBIAN_FRONTEND=noninteractive
ENV TZ=UTC
ENV SRS_DAEMON=off
ENV SRS_IN_DOCKER=on
ENV SRS_SRS_LOG_TANK=console

# Install runtime dependencies
RUN apt-get update && apt-get install -y \
    libssl3 \
    libsrtp2-1 \
    libopus0 \
    ca-certificates \
    curl \
    && rm -rf /var/lib/apt/lists/*

# Create SRS user and directories
RUN useradd -r -s /bin/false srs && \
    mkdir -p /usr/local/srs/conf \
             /usr/local/srs/objs/logs \
             /usr/local/srs/objs/nginx/html \
    && chown -R srs:srs /usr/local/srs

# Copy SRS v7 binary and default configuration from builder (trunk directory)
COPY --from=builder /tmp/srs/trunk/objs/srs /usr/local/srs/objs/
COPY --from=builder /tmp/srs/trunk/conf/full.conf /usr/local/srs/conf/srs.conf

# Set permissions
RUN chmod +x /usr/local/srs/objs/srs && \
    chown -R srs:srs /usr/local/srs

# Set working directory
WORKDIR /usr/local/srs

# Expose ports
EXPOSE 1935 1985 8080 8000/udp 10080/udp 5060 9000

# Health check
HEALTHCHECK --interval=30s --timeout=10s --start-period=5s --retries=3 \
    CMD curl -f http://localhost:1985/api/v1/summaries || exit 1

# Switch to srs user
USER srs

# Default command
CMD ["./objs/srs", "-c", "conf/srs.conf"]