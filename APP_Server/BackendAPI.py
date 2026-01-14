from flask import Flask, request, jsonify
from flask_cors import CORS
import nltk
from nltk.corpus import stopwords
from nltk.tokenize import sent_tokenize, word_tokenize
from nltk.probability import FreqDist
import math
import re
import os
import docx
import pydub
import speech_recognition as sr
import tempfile
import time
import subprocess
import traceback
import requests
import PyPDF2  
import json

app = Flask(__name__)
CORS(app) 

# AssemblyAI API Key
ASSEMBLYAI_API_KEY = "key"
ASSEMBLYAI_BASE_URL = "https://api.assemblyai.com/v2"

# Download required NLTK data
nltk.download('punkt')
nltk.download('stopwords')
nltk.download('punkt_tab', quiet=True, raise_on_error=False)

# Try to download additional language resources
try:
    nltk.download('romanian', quiet=True)
    nltk.download('russian', quiet=True)
except:
    print("Note: Could not download all language packages. Some languages may fallback to English.")

# Get stopwords for different languages
stopwords_en = set(stopwords.words('english'))
stopwords_ro = set(stopwords.words('romanian')) if 'romanian' in stopwords.fileids() else set()
stopwords_ru = set(stopwords.words('russian')) if 'russian' in stopwords.fileids() else set()

def get_stopwords(language):
    # Map user-friendly language names to NLTK language codes
    language_map = {
        'english': 'english',
        'română': 'romanian',
        'русский': 'russian'
    }
    
    # Get the NLTK language code or default to English
    nltk_lang = language_map.get(language, 'english')
    
    try:
        return set(stopwords.words(nltk_lang))
    except:
        print(f"Warning: Could not get stopwords for {nltk_lang}, using empty set")
        return set()  # Return empty set if language not available

def extract_text_from_docx(file_path):
    try:
        doc = docx.Document(file_path)
        full_text = []
        for para in doc.paragraphs:
            full_text.append(para.text)
        return '\n'.join(full_text)
    except Exception as e:
        print(f"Error extracting text from DOCX: {e}")
        return ""

# Added function to extract text from PDF files
def extract_text_from_pdf(file_path):
    try:
        print(f"Processing PDF file: {file_path}")
        text = ""
        
        # Open the PDF file
        with open(file_path, 'rb') as file:
            # Create a PDF reader object
            pdf_reader = PyPDF2.PdfReader(file)
            
            # Get the number of pages
            num_pages = len(pdf_reader.pages)
            print(f"PDF has {num_pages} pages")
            
            # Extract text from each page
            for page_num in range(num_pages):
                page = pdf_reader.pages[page_num]
                page_text = page.extract_text()
                if page_text:
                    text += page_text + "\n\n"
        
        if not text.strip():
            print("Warning: No text extracted from PDF")
            return "No text could be extracted from the PDF file. The file might be scanned or contain images only."
        
        print(f"Successfully extracted {len(text)} characters from PDF")
        return text
    except Exception as e:
        error_msg = str(e)
        tb = traceback.format_exc()
        print(f"Error extracting text from PDF: {error_msg}\n{tb}")
        return f"Error in PDF text extraction: {error_msg}"

def extract_text_from_audio(file_path):
    try:
        r = sr.Recognizer()
        audio = sr.AudioFile(file_path)
        print(f"Processing audio file: {file_path}")
        
        # Get audio duration using pydub
        try:
            audio_segment = pydub.AudioSegment.from_file(file_path)
            duration_seconds = len(audio_segment) / 1000  # Convert to seconds
            print(f"Audio duration: {duration_seconds} seconds")
            
            # For long audio, process in chunks
            if duration_seconds > 30:
                return extract_text_from_audio_in_chunks(file_path, duration_seconds)
        except Exception as e:
            print(f"Could not determine audio duration: {e}")
            # Continue with standard approach
        
        with audio as source:
            print("Reading audio file...")
            audio_data = r.record(source)
            print("Audio read, recognizing speech...")
            text = r.recognize_google(audio_data)
            print(f"Speech recognition complete, extracted {len(text)} characters")
            return text
    except Exception as e:
        error_msg = str(e)
        tb = traceback.format_exc()
        print(f"Error extracting text from audio: {error_msg}\n{tb}")
        return f"Error in speech recognition: {error_msg}"

def extract_text_from_audio_in_chunks(file_path, duration_seconds):
    try:
        r = sr.Recognizer()
        chunk_size = 15  # in seconds
        full_text = []
        
        for i in range(0, int(duration_seconds), chunk_size):
            print(f"Processing chunk {i//chunk_size + 1} of {math.ceil(duration_seconds/chunk_size)}")
            
            # Create a temporary file for the chunk
            temp_chunk = tempfile.NamedTemporaryFile(suffix='.wav', delete=False)
            temp_chunk_path = temp_chunk.name
            temp_chunk.close()
            
            # Extract chunk using ffmpeg
            start_time = i
            duration = min(chunk_size, duration_seconds - i)
            
            cmd = [
                'ffmpeg', '-i', file_path, 
                '-ss', str(start_time), '-t', str(duration),
                '-acodec', 'pcm_s16le', '-ar', '44100', '-ac', '2',
                temp_chunk_path
            ]
            
            try:
                process = subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
                if process.returncode == 0:
                    # Process this chunk
                    audio = sr.AudioFile(temp_chunk_path)
                    with audio as source:
                        audio_data = r.record(source)
                        chunk_text = r.recognize_google(audio_data)
                        full_text.append(chunk_text)
                        print(f"Chunk {i//chunk_size + 1} processed successfully")
                else:
                    error_msg = process.stderr.decode('utf-8', errors='replace')
                    print(f"FFmpeg error on chunk {i//chunk_size + 1}: {error_msg}")
                    full_text.append(f"[Audio segment {i}-{i+duration} sec could not be transcribed]")
            except Exception as e:
                print(f"Error processing chunk {i//chunk_size + 1}: {e}")
                full_text.append(f"[Audio segment {i}-{i+duration} sec could not be transcribed]")
            finally:
                # Clean up temp chunk file
                try:
                    if os.path.exists(temp_chunk_path):
                        os.unlink(temp_chunk_path)
                except Exception as e:
                    print(f"Warning: Could not delete temporary chunk file: {e}")
        
        return " ".join(full_text)
    except Exception as e:
        print(f"Error in chunked audio processing: {e}")
        traceback.print_exc()
        return f"Error processing audio in chunks: {str(e)}"

# New function to upload files to AssemblyAI
def upload_file_to_assemblyai(file_path):
    """
    Uploads a file to AssemblyAI for transcription
    Returns the upload URL if successful, or None if failed
    """
    try:
        print(f"Uploading file to AssemblyAI: {file_path}")
        
        # Open the file in binary mode and get its data
        with open(file_path, "rb") as file:
            file_data = file.read()
            
        # Upload the file to AssemblyAI
        upload_url = f"{ASSEMBLYAI_BASE_URL}/upload"
        headers = {
            "authorization": ASSEMBLYAI_API_KEY,
            "content-type": "application/octet-stream"
        }
        
        upload_response = requests.post(upload_url, headers=headers, data=file_data)
        
        if upload_response.status_code == 200:
            response_data = upload_response.json()
            print(f"File uploaded successfully: {response_data['upload_url']}")
            return response_data['upload_url']
        else:
            print(f"Failed to upload file: {upload_response.text}")
            return None
            
    except Exception as e:
        print(f"Error uploading file to AssemblyAI: {e}")
        traceback.print_exc()
        return None

# New function to transcribe audio or video using AssemblyAI
def transcribe_with_assemblyai(file_path):
    """
    Transcribes audio/video using AssemblyAI API
    Returns the transcribed text if successful
    """
    try:
        # First, upload the file
        upload_url = upload_file_to_assemblyai(file_path)
        if not upload_url:
            return "Failed to upload file to transcription service"
        
        # Submit the file for transcription
        transcript_url = f"{ASSEMBLYAI_BASE_URL}/transcript"
        headers = {
            "authorization": ASSEMBLYAI_API_KEY,
            "content-type": "application/json"
        }
        
        # Configure the transcription request
        data = {
            "audio_url": upload_url,
            "language_detection": True  # Enable language detection
        }
        
        # Submit the transcription request
        response = requests.post(transcript_url, json=data, headers=headers)
        
        if response.status_code != 200:
            print(f"Failed to submit transcription job: {response.text}")
            return f"Failed to submit transcription job: {response.text}"
        
        transcript_id = response.json()['id']
        print(f"Transcription job submitted with ID: {transcript_id}")
        
        # Poll for the transcription result
        polling_url = f"{ASSEMBLYAI_BASE_URL}/transcript/{transcript_id}"
        
        while True:
            response = requests.get(polling_url, headers=headers)
            response_data = response.json()
            
            if response_data['status'] == 'completed':
                print(f"Transcription completed: {len(response_data['text'])} characters")
                return response_data['text']
            elif response_data['status'] == 'error':
                error_message = response_data.get('error', 'Unknown error')
                print(f"Transcription failed: {error_message}")
                return f"Transcription failed: {error_message}"
            else:
                # Wait before polling again
                print(f"Transcription status: {response_data['status']}, waiting...")
                time.sleep(5)
                
    except Exception as e:
        error_msg = str(e)
        tb = traceback.format_exc()
        print(f"Error in AssemblyAI transcription: {error_msg}\n{tb}")
        return f"Error in transcription: {error_msg}"

# Modified function to use AssemblyAI for video transcription
def extract_text_from_video(file_path):
    try:
        print(f"Processing video file with AssemblyAI: {file_path}")
        
        # Use AssemblyAI for transcription
        transcribed_text = transcribe_with_assemblyai(file_path)
        
        # Return the transcribed text
        return transcribed_text
        
    except Exception as e:
        error_msg = str(e)
        tb = traceback.format_exc()
        print(f"Error extracting text from video: {error_msg}\n{tb}")
        return f"Error extracting text from video: {error_msg}"

def summarize_text(text, percentage, language):
    if not text or not text.strip():
        return ""

    # Map user-friendly language names to NLTK language codes for punkt
    language_map = {
        'english': 'english',
        'română': 'romanian', 
        'русский': 'russian'
    }
    
    # Get the NLTK language code or default to English
    nltk_lang = language_map.get(language, 'english')
    
    try:
        # Tokenize the text into sentences using the specified language
        sentences = sent_tokenize(text, language=nltk_lang)
    except LookupError:
        # Fall back to English if the language isn't available
        print(f"Language {nltk_lang} not available for sentence tokenization, falling back to English")
        sentences = sent_tokenize(text)
    
    # If text is too short, return as is
    if len(sentences) <= 3:
        return text
        
    # Get stopwords for the selected language
    stop_words = get_stopwords(language)
    
    # Tokenize words and create frequency distribution
    words = [word.lower() for sentence in sentences 
             for word in word_tokenize(sentence) 
             if word.isalnum() and word.lower() not in stop_words]
    
    freq_dist = FreqDist(words)
    
    # Calculate sentence scores based on word frequency
    sentence_scores = []
    for sentence in sentences:
        words_in_sentence = [word.lower() for word in word_tokenize(sentence) 
                             if word.isalnum() and word.lower() not in stop_words]
        if not words_in_sentence:
            sentence_scores.append(0)
            continue
            
        score = sum(freq_dist[word] for word in words_in_sentence) / len(words_in_sentence)
        sentence_scores.append(score)
    
    # Determine how many sentences to keep
    n_sentences = max(1, math.ceil(len(sentences) * percentage))
    
    # Get indices of top sentences
    indices = sorted(range(len(sentence_scores)), key=lambda i: sentence_scores[i], reverse=True)[:n_sentences]
    
    # Sort indices to preserve original order
    indices.sort()
    
    # Create summary
    summary = ' '.join([sentences[i] for i in indices])
    
    return summary

@app.route('/summarize', methods=['POST'])
def summarize():
    try:
        data = request.json
        
        if not data or 'text' not in data:
            return jsonify({'error': 'No text provided'}), 400
            
        text = data['text']
        percentage = float(data.get('percentage', 0.3))  # Default to 30%
        language = data.get('language', 'english')
        
        summary = summarize_text(text, percentage, language)
        return jsonify({'summary': summary})
    except Exception as e:
        traceback_str = traceback.format_exc()
        print(f"Error in summarize endpoint: {e}\n{traceback_str}")
        return jsonify({'error': str(e), 'traceback': traceback_str}), 500

@app.route('/summarize/file', methods=['POST'])
def summarize_file():
    if 'file' not in request.files:
        return jsonify({'error': 'No file provided'}), 400
        
    file = request.files['file']
    percentage = float(request.form.get('percentage', 0.3))  # Default to 30%
    language = request.form.get('language', 'english')
    
    # Create temp file to save the uploaded file
    temp_file = tempfile.NamedTemporaryFile(delete=False)
    temp_file_path = temp_file.name
    file.save(temp_file_path)
    temp_file.close()  # Close the file handle here
    
    try:
        # Process based on file type
        filename = file.filename.lower() if file.filename else ''
        text = ""
        
        print(f"Processing file: {filename}, size: {os.path.getsize(temp_file_path)}")
        
        if filename.endswith('.txt'):
            with open(temp_file_path, 'r', encoding='utf-8', errors='replace') as f:
                text = f.read()
        elif filename.endswith('.docx'):
            text = extract_text_from_docx(temp_file_path)
        elif filename.endswith('.pdf'):
            text = extract_text_from_pdf(temp_file_path)
        elif filename.endswith('.mp3') or filename.endswith('.wav') or filename.endswith('.ogg'):
            text = extract_text_from_audio(temp_file_path)
        elif filename.endswith(('.mp4', '.avi', '.mov', '.mkv')):
            text = extract_text_from_video(temp_file_path)
        else:
            return jsonify({'error': f'Unsupported file format: {filename}'}), 400
            
        # Summarize the extracted text
        if not text.strip():
            return jsonify({'error': f'Could not extract any text from the file: {filename}'}), 400
            
        summary = summarize_text(text, percentage, language)
        
        return jsonify({
            'summary': summary, 
            'original_text': text,
            'original_length': len(text),
            'sentences_count': len(sent_tokenize(text)),
            'summary_sentences_count': len(sent_tokenize(summary))
        })

    except Exception as e:
        traceback_str = traceback.format_exc()
        print(f"Error in summarize_file endpoint: {e}\n{traceback_str}")
        return jsonify({'error': str(e), 'traceback': traceback_str}), 500
    finally:
        # Add a delay before attempting to delete
        time.sleep(1)
        try:
            if os.path.exists(temp_file_path):
                os.unlink(temp_file_path)
        except Exception as e:
            print(f"Warning: Could not delete temporary file {temp_file_path}: {e}")

@app.route('/extract', methods=['POST'])
def extract_content():
    if 'file' not in request.files:
        return jsonify({'error': 'No file provided'}), 400
        
    file = request.files['file']
    
    # Create temp file to save the uploaded file
    temp_file = tempfile.NamedTemporaryFile(delete=False)
    temp_file_path = temp_file.name
    file.save(temp_file_path)
    temp_file.close()  # Close the file handle
    
    try:
        # Process based on file type
        filename = file.filename.lower() if file.filename else ''
        text = ""
        
        print(f"Extracting content from file: {filename}")
        
        if filename.endswith('.txt'):
            with open(temp_file_path, 'r', encoding='utf-8', errors='replace') as f:
                text = f.read()
        elif filename.endswith('.docx'):
            text = extract_text_from_docx(temp_file_path)
        elif filename.endswith('.pdf'):
            text = extract_text_from_pdf(temp_file_path)
        elif filename.endswith('.mp3') or filename.endswith('.wav') or filename.endswith('.ogg'):
            text = extract_text_from_audio(temp_file_path)
        elif filename.endswith(('.mp4', '.avi', '.mov', '.mkv')):
            text = extract_text_from_video(temp_file_path)
        else:
            return jsonify({'error': f'Unsupported file format: {filename}'}), 400
            
        if not text.strip():
            return jsonify({'error': f'Could not extract any text from the file: {filename}'}), 400
            
        return jsonify({
            'text': text,
            'filename': filename,
            'size': os.path.getsize(temp_file_path)
        })

    except Exception as e:
        traceback_str = traceback.format_exc()
        print(f"Error in extract_content endpoint: {e}\n{traceback_str}")
        return jsonify({'error': str(e), 'traceback': traceback_str}), 500
    finally:
        # Add a delay before attempting to delete
        time.sleep(1)
        try:
            if os.path.exists(temp_file_path):
                os.unlink(temp_file_path)
        except Exception as e:
            print(f"Warning: Could not delete temporary file {temp_file_path}: {e}")

@app.route('/health', methods=['GET'])
def health_check():
    return jsonify({
        'status': 'ok', 
        'message': 'API server is running',
        'supported_languages': ['english', 'română', 'русский'],
        'supported_formats': ['.txt', '.docx', '.pdf', '.mp3', '.wav', '.ogg', '.mp4', '.avi', '.mov', '.mkv'],
        'assemblyai_integration': True
    })

def check_dependencies():
    """Check if all required dependencies are installed and working"""
    issues = []
    
    # Check ffmpeg
    try:
        result = subprocess.run(['ffmpeg', '-version'], stdout=subprocess.PIPE, stderr=subprocess.PIPE)
        if result.returncode != 0:
            issues.append("FFmpeg not found or not working")
        else:
            print("FFmpeg found and working")
    except Exception:
        issues.append("FFmpeg not found or not working")
    
    # Check speech recognition
    try:
        import speech_recognition as sr
        r = sr.Recognizer()
        print("Speech recognition module working properly")
    except Exception:
        issues.append("Speech recognition module not working properly")
    
    # Check docx
    try:
        import docx
        print("python-docx module installed properly")
    except Exception:
        issues.append("python-docx module not installed properly")
    
    # Check pydub
    try:
        import pydub
        print("pydub module installed properly")
    except Exception:
        issues.append("pydub module not installed properly")
    
    # Check PyPDF2
    try:
        import PyPDF2
        print("PyPDF2 module installed properly")
    except Exception:
        issues.append("PyPDF2 module not installed properly")
    
    # Check requests - needed for AssemblyAI API
    try:
        import requests
        print("requests module installed properly")
    except Exception:
        issues.append("requests module not installed properly")
    
    # Check AssemblyAI API key
    if not ASSEMBLYAI_API_KEY:
        issues.append("AssemblyAI API key not set")
    else:
        print("AssemblyAI API key configured")
    
    if issues:
        print("WARNING: The following issues were detected:")
        for issue in issues:
            print(f"- {issue}")
        print("Some functionality may not work as expected.")
    else:
        print("All dependencies check passed!")

if __name__ == '__main__':
    check_dependencies()
    app.run(host='0.0.0.0', port=5000, debug=True)