FROM 10.190.25.57/library/cuda:12.2.2-cudnn8-devel-ubuntu22.04-cv2-conda-fast-reid-v1

# Set timezone in a single layer
RUN ln -snf /usr/share/zoneinfo/PRC /etc/localtime && echo PRC > /etc/timezone

# Set working directory
WORKDIR /opt/application/{{deployment_name}}

# Copy application files
COPY ${file} .

# Create configuration file using heredoc (more efficient than multiple echo commands)
RUN cat > sign_config.yaml << 'EOF'
MODEL_PATH: /data/cicd_cv/model_save/sign_v2505272/model_best.pth
CONFIG_FILE: /data/cicd_cv/model_save/sign_v2505272/config.yaml
BATCH_SIZE: 16
THRESH: 0.9
SCENES:
  0: fu
  1: zheng
SERVER:
  HOST: 0.0.0.0
  PORT: 29338
LOGGING:
  LEVEL: DEBUG
  LOG_DIR: /var/logs/sign_detection
  ROTATION_WHEN: MIDNIGHT
  BACKUP_COUNT: 7
  FORMAT: "%(asctime)s - %(levelname)s - %(message)s"
ENVIRONMENT:
  KMP_DUPLICATE_LIB_OK: "TRUE"
EOF

# Create startup script using heredoc and make it executable
RUN cat > start.sh << 'EOF' && chmod +x start.sh
#!/bin/bash
set -e

export TF_FORCE_GPU_ALLOW_GROWTH=true
cd fast-reid/sign_inference
conda activate fast-reid

# Start the application with proper error handling
exec gunicorn -w 60 -b 0.0.0.0:29338 -t 30 \
    --access-logfile /var/logs/sign_detection/access.log \
    --error-logfile /var/logs/sign_detection/error.log \
    --capture-output \
    api_detection_scene:app
EOF

# Create log directory
RUN mkdir -p /var/logs/sign_detection

# Use exec form for better signal handling
CMD ["./start.sh"]