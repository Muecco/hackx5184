import os
import re
from fastapi import FastAPI, Request
from fastapi.responses import HTMLResponse
from fastapi.staticfiles import StaticFiles
from pydantic import BaseModel
import requests
from dotenv import load_dotenv

# Load environment variables from .env file and override cached variables
load_dotenv(override=True)

app = FastAPI(title="PMSSS Smart Assistant API")

# Mount the static directory to serve HTML/CSS/JS
app.mount("/static", StaticFiles(directory="static"), name="static")

# Load the PRD content as context for the LLM
PRD_CONTENT = ""
try:
    with open("docs/PRD.md", "r", encoding="utf-8") as f:
        PRD_CONTENT = f.read()
except Exception as e:
    print(f"Warning: Could not read PRD.md. Ensure it is located in docs/PRD.md. Error: {e}")

class ChatRequest(BaseModel):
    message: str

@app.get("/", response_class=HTMLResponse)
async def get_chat_ui():
    """Serves the main Chat interface using static/index.html"""
    try:
        with open("static/index.html", "r", encoding="utf-8") as f:
            return HTMLResponse(content=f.read(), status_code=200)
    except Exception as e:
        return HTMLResponse(content=f"<h1>Error loading UI: {e}</h1>", status_code=500)

@app.post("/api/chat")
async def chat_endpoint(req: ChatRequest):
        
    user_msg = req.message
    
    # Simple fallback using an open inference API or mock if API key is not present.
    # In a real scenario, you use the proper google-genai SDK.
    api_key = os.environ.get("GEMINI_API_KEY")
    
    # We construct a system prompt instructing the bot
    system_instruction = f"""
    You are the PMSSS (Paperless Scholarship Disbursement System) Smart Assistant. 
    Your job is to answer questions from Students and Institute Nodal Officers accurately, 
    based strictly on the PMSSS guidelines provided below. 
    Be helpful, clear, and concise.

    --- PMSSS PRD CONTEXT ---
    {PRD_CONTENT}
    --- END CONTEXT ---
    """

    if not api_key:
        # Mock response for local testing without an API key
        return {"response": f"*(Mock Mode - No GEMINI_API_KEY found)*\n\nI am the PMSSS assistant. I received your message: '{user_msg}'.\nTo enable AI responses, please set the GEMINI_API_KEY environment variable before running the server."}

    # If we have an API key, we call the Gemini API REST endpoint directly for simplicity.
    url = f"https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key={api_key}"
    
    headers = {
        "Content-Type": "application/json"
    }
    
    payload = {
        "systemInstruction": {
            "parts": [{"text": system_instruction}]
        },
        "contents": [
            {
                "parts": [{"text": user_msg}]
            }
        ]
    }
    
    try:
        response = requests.post(url, headers=headers, json=payload)
        response.raise_for_status()
        data = response.json()
        
        # Extract the text response
        candidates = data.get("candidates", [])
        if candidates and candidates[0].get("content", {}).get("parts"):
            ai_text = candidates[0]["content"]["parts"][0].get("text", "I'm sorry, I couldn't generate a response.")
            return {"response": ai_text}
        else:
             return {"response": "Error: Unexpected response format from AI provider."}
             
    except Exception as e:
        print("API Error:", e)
        return {"response": f"I'm sorry, I encountered an error communicating with the AI service. Please try again later. Error snippet: {str(e)[:50]}"}
