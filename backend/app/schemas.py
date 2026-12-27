"""Contrat d'API (Pydantic) : ce que l'application mobile peut compter recevoir."""
from typing import Dict, List, Optional

from pydantic import BaseModel, Field


class Skill(BaseModel):
    name: str
    level: str = "confirmé"          # junior | confirmé | expert
    evidence: Optional[str] = None    # phrase du CV qui prouve la competence


class UploadResponse(BaseModel):
    cv_id: str
    skills: List[Skill]
    chars: int
    degraded: bool = False            # True si le LLM n'a pas pu etre utilise


class SkillsUpdate(BaseModel):
    skills: List[str] = Field(max_length=100)


class MatchRequest(BaseModel):
    cv_id: str
    offer_text: str = Field(min_length=40, max_length=20000,
                            description="Texte brut de l'offre")
    offer_title: str = Field(default="", max_length=300)


class OfferUrlRequest(BaseModel):
    url: str = Field(min_length=8, max_length=2000)


class OfferUrlResponse(BaseModel):
    title: str
    text: str
    source: str


class SkillGap(BaseModel):
    name: str
    importance: float                 # 0..1 selon la place dans l'offre
    similarity: float                 # couverture 0..1 (0.4 = technologie proche)
    best_cv_match: Optional[str] = None
    bonus: bool = False               # "serait un plus" dans l'offre


class MatchResponse(BaseModel):
    score: float
    breakdown: Dict[str, float]
    matched: List[str]
    missing: List[SkillGap]
    required: List[str]
    via: Dict[str, str] = {}          # competence acquise -> competence du CV qui la prouve
    bonus: List[str] = []
    offer_title: str = ""
    degraded: bool = False
    analysis_id: Optional[str] = None


class AdviceItem(BaseModel):
    title: str
    action: str
    example: str = ""
    priority: str = "moyenne"         # haute | moyenne | basse


class AdviceResponse(BaseModel):
    advice: List[AdviceItem]
    degraded: bool = False


class HistoryItem(BaseModel):
    id: str
    created_at: str
    score: float
    offer_title: str
    cv_filename: str


class HistoryDetail(BaseModel):
    id: str
    created_at: str
    cv_filename: str
    offer_title: str
    match: MatchResponse
    advice: Optional[AdviceResponse] = None


class Trend(BaseModel):
    id: str
    score: float
    offer_title: str
    created_at: str


class MissingCount(BaseModel):
    name: str
    count: int                        # nombre d'offres qui la demandent


class StatsResponse(BaseModel):
    offers: int
    average: float
    best: float
    trend: List[Trend]                # de la plus ancienne a la plus recente
    top_missing: List[MissingCount]


class CvItem(BaseModel):
    id: str
    filename: str
    created_at: str
    skills: List[Skill]
