import os
from dotenv import load_dotenv

load_dotenv()

class Config:
    SOURCE_URL = (
        f"postgresql://{os.getenv('SOURCE_DB_USER')}:{os.getenv('SOURCE_DB_PASSWORD')}"
        f"@{os.getenv('SOURCE_DB_HOST')}:{os.getenv('SOURCE_DB_PORT')}/{os.getenv('SOURCE_DB_NAME')}"
    )
    WAREHOUSE_URL = (
        f"postgresql://{os.getenv('WAREHOUSE_DB_USER')}:{os.getenv('WAREHOUSE_DB_PASSWORD')}"
        f"@{os.getenv('WAREHOUSE_DB_HOST')}:{os.getenv('WAREHOUSE_DB_PORT')}/{os.getenv('WAREHOUSE_DB_NAME')}"
    )
