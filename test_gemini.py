import requests
import os
from dotenv import load_dotenv

load_dotenv()

api_key = os.environ.get('GEMINI_API_KEY')
print(f"API Key present: {bool(api_key)}")

url = f'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key={api_key}'

headers = {'Content-Type': 'application/json'}
payload = {
    'system_instruction': { # In my previous code I used systemInstruction (camelCase), let's check the API docs shape. Actually, Google's API uses both depending on the SDK vs REST.
        'parts': [{'text': 'You are a helpful assistant.'}]
    }, 
    'contents': [{'parts': [{'text': 'Hello'}]}]
}

response = requests.post(url, headers=headers, json=payload)
print(response.status_code)
print(response.text)
