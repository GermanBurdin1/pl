module.exports = {
  apps: [
    {
      name: 'api-gateway',
      script: './services/api-gateway/dist/main.js',
      cwd: '/www/wwwroot',
      instances: 1,
      exec_mode: 'fork',
      env: {
        NODE_ENV: 'production',
        PORT: 3000
      },
      env_production: {
        NODE_ENV: 'production',
        PORT: 3000
      },
      error_file: './logs/api-gateway-error.log',
      out_file: './logs/api-gateway-out.log',
      log_file: './logs/api-gateway.log',
      time: true,
      max_memory_restart: '1G',
      restart_delay: 4000,
      max_restarts: 10,
      min_uptime: '10s',
      wait_ready: true,
      listen_timeout: 10000,
      kill_timeout: 5000
    },
    {
      name: 'auth-service',
      script: './services/auth-service/dist/main.js',
      cwd: '/www/wwwroot',
      instances: 1,
      exec_mode: 'fork',
      env: {
        NODE_ENV: 'production',
        PORT: 3001
      },
      error_file: './logs/auth-service-error.log',
      out_file: './logs/auth-service-out.log',
      log_file: './logs/auth-service.log',
      time: true
    },
    {
      name: 'file-service',
      script: './services/file-service/dist/main.js',
      cwd: '/www/wwwroot',
      instances: 1,
      exec_mode: 'fork',
      env: {
        NODE_ENV: 'production',
        PORT: 3002
      },
      error_file: './logs/file-service-error.log',
      out_file: './logs/file-service-out.log',
      log_file: './logs/file-service.log',
      time: true
    },
    {
      name: 'lesson-service',
      script: './services/lesson-service/dist/main.js',
      cwd: '/www/wwwroot',
      instances: 1,
      exec_mode: 'fork',
      env: {
        NODE_ENV: 'production',
        PORT: 3003
      },
      error_file: './logs/lesson-service-error.log',
      out_file: './logs/lesson-service-out.log',
      log_file: './logs/lesson-service.log',
      time: true
    },
    {
      name: 'vocabulary-service',
      script: './services/vocabulary-service/dist/main.js',
      cwd: '/www/wwwroot',
      instances: 1,
      exec_mode: 'fork',
      env: {
        NODE_ENV: 'production',
        PORT: 3004
      },
      error_file: './logs/vocabulary-service-error.log',
      out_file: './logs/vocabulary-service-out.log',
      log_file: './logs/vocabulary-service.log',
      time: true
    },
    {
      name: 'mindmap-service',
      script: './services/mindmap-service/dist/main.js',
      cwd: '/www/wwwroot',
      instances: 1,
      exec_mode: 'fork',
      env: {
        NODE_ENV: 'production',
        PORT: 3005
      },
      error_file: './logs/mindmap-service-error.log',
      out_file: './logs/mindmap-service-out.log',
      log_file: './logs/mindmap-service.log',
      time: true
    },
    {
      name: 'payment-service',
      script: './services/payment-service/dist/main.js',
      cwd: '/www/wwwroot',
      instances: 1,
      exec_mode: 'fork',
      env: {
        NODE_ENV: 'production',
        PORT: 3006
      },
      error_file: './logs/payment-service-error.log',
      out_file: './logs/payment-service-out.log',
      log_file: './logs/payment-service.log',
      time: true
    },
    {
      name: 'statistics-service',
      script: './services/statistics-service/dist/main.js',
      cwd: '/www/wwwroot',
      instances: 1,
      exec_mode: 'fork',
      env: {
        NODE_ENV: 'production',
        PORT: 3007
      },
      error_file: './logs/statistics-service-error.log',
      out_file: './logs/statistics-service-out.log',
      log_file: './logs/statistics-service.log',
      time: true
    }
    // notifications-service работает в Docker, не через PM2
  ]
};
