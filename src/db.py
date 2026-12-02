import time
from functools import wraps
from sqlalchemy import create_engine
from config import Config
from logger import get_logger

logger = get_logger()

source_engine = create_engine(Config.SOURCE_URL, pool_pre_ping=True)
warehouse_engine = create_engine(Config.WAREHOUSE_URL, pool_pre_ping=True)

def with_retry(max_attempts: int = 3, delay_seconds: int = 5):
    def decorator(func):
        @wraps(func)
        def wrapper(*args, **kwargs):
            for attempt in range(1, max_attempts + 1):
                try:
                    return func(*args, **kwargs)
                except Exception as exc:
                    logger.warning(f"Attempt {attempt}/{max_attempts} failed for {func.__name__}: {exc}")
                    if attempt == max_attempts:
                        logger.error(f"All {max_attempts} attempts failed for {func.__name__}.")
                        raise
                    time.sleep(delay_seconds)
        return wrapper
    return decorator
