from flask import Flask, request, jsonify
from datetime import datetime
import os

app = Flask(__name__)

@app.route('/', methods=['GET'])
def get_time_ip():
    timestamp = datetime.utcnow().isoformat() + 'Z'
    client_ip = request.headers.get('X-Forwarded-For', request.remote_addr, '127.0.0.1')
    return jsonify({"timestamp": timestamp, "ip": client_ip})

if __name__ == '__main__':
    port = int(os.environ.get('PORT', 8080))
    app.run(host='0.0.0.0', port=port, debug=False)