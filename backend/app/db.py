"""Persistance SQLAlchemy : 5 tables (User, CV, CV_SKILL, JOB_OFFER, ANALYSIS)."""
import uuid
from datetime import datetime, timezone

from sqlalchemy import (Boolean, DateTime, Float, ForeignKey, String, Text,
                        create_engine)
from sqlalchemy.orm import (DeclarativeBase, Mapped, mapped_column,
                            relationship, sessionmaker)

from app import config


def _id():
    return uuid.uuid4().hex


def _now():
    return datetime.now(timezone.utc)


class Base(DeclarativeBase):
    pass


class User(Base):
    """Utilisateur anonyme identifie par l'identifiant de son telephone."""
    __tablename__ = "user"
    id: Mapped[str] = mapped_column(String(64), primary_key=True)
    created_at: Mapped[datetime] = mapped_column(DateTime, default=_now)


class CV(Base):
    __tablename__ = "cv"
    id: Mapped[str] = mapped_column(String(32), primary_key=True, default=_id)
    user_id: Mapped[str] = mapped_column(ForeignKey("user.id"), index=True)
    filename: Mapped[str] = mapped_column(String(255))
    text: Mapped[str] = mapped_column(Text)          # texte ANONYMISE
    created_at: Mapped[datetime] = mapped_column(DateTime, default=_now)
    skills: Mapped[list["CVSkill"]] = relationship(
        cascade="all, delete-orphan", lazy="selectin")
    analyses: Mapped[list["Analysis"]] = relationship(
        cascade="all, delete-orphan", back_populates="cv")


class CVSkill(Base):
    __tablename__ = "cv_skill"
    id: Mapped[str] = mapped_column(String(32), primary_key=True, default=_id)
    cv_id: Mapped[str] = mapped_column(ForeignKey("cv.id"), index=True)
    name: Mapped[str] = mapped_column(String(100))
    level: Mapped[str] = mapped_column(String(20), default="confirmé")
    evidence: Mapped[str | None] = mapped_column(Text, nullable=True)


class JobOffer(Base):
    __tablename__ = "job_offer"
    id: Mapped[str] = mapped_column(String(32), primary_key=True, default=_id)
    user_id: Mapped[str] = mapped_column(ForeignKey("user.id"), index=True)
    text: Mapped[str] = mapped_column(Text)
    title: Mapped[str] = mapped_column(String(200), default="")
    text_hash: Mapped[str] = mapped_column(String(64), index=True)
    source_url: Mapped[str | None] = mapped_column(String(2000), nullable=True)
    created_at: Mapped[datetime] = mapped_column(DateTime, default=_now)
    analyses: Mapped[list["Analysis"]] = relationship(
        cascade="all, delete-orphan", back_populates="offer")


class Analysis(Base):
    __tablename__ = "analysis"
    id: Mapped[str] = mapped_column(String(32), primary_key=True, default=_id)
    user_id: Mapped[str] = mapped_column(ForeignKey("user.id"), index=True)
    cv_id: Mapped[str] = mapped_column(ForeignKey("cv.id"), index=True)
    offer_id: Mapped[str] = mapped_column(ForeignKey("job_offer.id"), index=True)
    score: Mapped[float] = mapped_column(Float)
    result_json: Mapped[str] = mapped_column(Text)
    advice_json: Mapped[str | None] = mapped_column(Text, nullable=True)
    degraded: Mapped[bool] = mapped_column(Boolean, default=False)
    created_at: Mapped[datetime] = mapped_column(DateTime, default=_now)
    cv: Mapped[CV] = relationship(back_populates="analyses")
    offer: Mapped[JobOffer] = relationship(back_populates="analyses")


def make_engine(url=None):
    url = url or config.database_url()
    if url.startswith("sqlite"):
        path = url.replace("sqlite:///", "", 1)
        if path and path != ":memory:":
            import os
            os.makedirs(os.path.dirname(path) or ".", exist_ok=True)
        return create_engine(url, connect_args={"check_same_thread": False})
    return create_engine(url, pool_pre_ping=True)


engine = make_engine()
SessionLocal = sessionmaker(bind=engine, expire_on_commit=False)


def init_db():
    Base.metadata.create_all(engine)


def get_db():
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()
