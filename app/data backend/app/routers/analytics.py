from typing import Annotated
from fastapi import APIRouter, Query
from pydantic import BaseModel, Field
from ..dependencies import Repository
from ..schemas import ScenarioVersion
from .catalog import PageNumber, RecordId

router=APIRouter(tags=['Analytics and documents'])
class VoidDocument(BaseModel):
    reason: str=Field(min_length=1,max_length=500)

@router.get('/analytics')
def analytics(repo: Repository):
    return repo.analytics()

@router.get('/documents')
def documents(repo: Repository,page: PageNumber=1):
    return repo.documents(page)

@router.get('/documents/{document_number}')
def document(document_number: RecordId, repo: Repository,
             maskNames: bool=True):
    return repo.get_document(document_number,maskNames)

@router.post('/scenarios/{scenario_id}/documents',status_code=201)
def issue(scenario_id: RecordId,data: ScenarioVersion,repo: Repository):
    return repo.issue_document(scenario_id,data.expectedVersion)

@router.post('/documents/{document_number}/void')
def void(document_number: int,data: VoidDocument,repo: Repository):
    return repo.void_document(document_number,data.reason.strip())
