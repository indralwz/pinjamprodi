import re
from datetime import date
from typing import Literal

from .database import today

from pydantic import BaseModel, ConfigDict, Field, field_validator, model_validator


class Schema(BaseModel):
    model_config = ConfigDict(str_strip_whitespace=True, extra='forbid')


class Login(Schema):
    email: str = Field(max_length=150)
    password: str = Field(min_length=1, max_length=128)

    @field_validator('email')
    @classmethod
    def email_valid(cls, value):
        if not re.fullmatch(r'[^\s@]+@[^\s@]+\.[^\s@]+', value):
            raise ValueError('Format email tidak valid.')
        return value.lower()


class Register(Login):
    @field_validator('password')
    @classmethod
    def password_valid(cls, value):
        if len(value) < 8 or not re.search(r'[A-Za-z]', value) or not re.search(r'\d', value):
            raise ValueError('Kata sandi minimal 8 karakter, berisi huruf dan angka.')
        return value


class Profile(Schema):
    name: str = Field(min_length=2, max_length=80)
    nim: str = Field(pattern=r'^[0-9]{8,20}$')
    angkatan: int = Field(ge=1900, strict=True)
    department: str = Field(min_length=2, max_length=100)

    @field_validator('angkatan')
    @classmethod
    def valid_year(cls, value):
        if value > today().year:
            raise ValueError('Tahun angkatan tidak boleh melebihi tahun ini.')
        return value

    @field_validator('department', 'name')
    @classmethod
    def valid_text(cls, value):
        if not any(c.isalpha() for c in value):
            raise ValueError('Nama dan prodi harus memuat huruf.')
        return ' '.join(value.split())


Category = Literal['Presentasi', 'Kabel', 'Audio', 'Komputasi', 'Dokumentasi']
Icon = Literal['projector', 'speaker', 'camera', 'mic', 'tripod', 'cable', 'hdmi', 'router',
               'laptop', 'screen', 'adapter', 'pointer']
CATEGORIES = Category.__args__
OWNER = 'Prodi Informatika & Sistem Informasi'
COUNTER = 'Loket TU Prodi'


class ItemInput(Schema):
    name: str = Field(min_length=3, max_length=80)
    code: str = Field(pattern=r'^[A-Z0-9-]{3,24}$')
    category: Category
    organization: str = Field(default=OWNER, min_length=3, max_length=100)
    description: str = Field(min_length=10, max_length=1500)
    location: str = Field(default=COUNTER, min_length=3, max_length=150)
    total: int = Field(ge=1, le=500)
    maintenance: int = Field(default=0, ge=0, le=500)
    max_days: int = Field(ge=1, le=30)
    icon: Icon = 'projector'
    color: Literal['blue', 'orange', 'mint', 'purple'] = 'blue'

    @model_validator(mode='after')
    def maintenance_valid(self):
        if self.maintenance > self.total:
            raise ValueError('Unit dalam pemeriksaan tidak boleh melebihi total unit.')
        return self


class LoanInput(Schema):
    item_id: int = Field(ge=1)
    quantity: int = Field(default=1, ge=1, le=500)
    start_date: date = Field(default_factory=today)
    end_date: date = Field(default_factory=lambda data: data['start_date'])
    purpose: str = Field(default='Kegiatan akademik prodi', min_length=10, max_length=500)
    request_key: str = Field(min_length=8, max_length=100, pattern=r'^[a-zA-Z0-9_-]+$')


class LoanAction(Schema):
    action: Literal['approve', 'reject', 'collect', 'return']
    note: str = Field(default='', max_length=500)
    condition: Literal['', 'Baik', 'Perlu pemeriksaan'] = ''
