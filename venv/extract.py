import pypdf
import os

pdf_path = "文档/HarmonyOS端编程指南 V1.0.0.pdf"
txt_path = "文档/HarmonyOS_guide.txt"

if not os.path.exists(pdf_path):
    print(f"Error: {pdf_path} not found")
else:
    reader = pypdf.PdfReader(pdf_path)
    text = ""
    for idx, page in enumerate(reader.pages):
        text += f"--- Page {idx + 1} ---\n"
        text += page.extract_text() + "\n"
    with open(txt_path, "w", encoding="utf-8") as f:
        f.write(text)
    print(f"Successfully extracted to {txt_path}")
