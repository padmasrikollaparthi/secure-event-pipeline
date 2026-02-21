import base64
import json
import os
import pg8000.dbapi

DB_USER = os.environ.get("DB_USER")
DB_PASSWORD = os.environ.get("DB_PASSWORD")   # secret injected by GCP
DB_NAME = os.environ.get("DB_NAME")
DB_HOST = os.environ.get("DB_HOST")

def process_event(event, context):
    pubsub_message = base64.b64decode(event['data']).decode('utf-8')
    message_json = json.loads(pubsub_message)

    bucket = message_json['bucket']
    name = message_json['name']

    conn = pg8000.dbapi.connect(
        user=DB_USER,
        password=DB_PASSWORD,
        host=DB_HOST,
        database=DB_NAME
    )

    cursor = conn.cursor()
    cursor.execute(
        "INSERT INTO events (bucket_name, file_name) VALUES (%s, %s);",
        (bucket, name)
    )
    conn.commit()

    cursor.close()
    conn.close()

