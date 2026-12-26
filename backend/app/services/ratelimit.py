"""Limitation de debit simple (fenetre glissante en memoire, par IP)."""
import time
from collections import defaultdict, deque

from fastapi import HTTPException, Request


class RateLimiter:
    def __init__(self, max_calls, per_seconds=60):
        self.max, self.window = max_calls, per_seconds
        self.hits = defaultdict(deque)

    def __call__(self, request: Request):
        ip = request.client.host if request.client else "?"
        now, q = time.monotonic(), self.hits[ip]
        while q and now - q[0] > self.window:
            q.popleft()
        if len(q) >= self.max:
            raise HTTPException(429, "Trop de requêtes, réessayez dans une minute.")
        q.append(now)
