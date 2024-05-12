unit iORM.Connection;

interface

uses
  iORM.Connection.Interfaces,
  iORM.ConnectionInfo.Interfaces

  ;

type
  // This is the base class for all connections
  TioConnectionBase = class(TInterfacedObject, IioConnection)
  strict private
    FConnectionInfo: IioConnectionInfo;
    FTransactionCounter: Integer;
  strict protected
    procedure DoStartTransaction; virtual; abstract;
    procedure DoCommitTransaction; virtual; abstract;
    procedure DoRollbackTransaction; virtual; abstract;
  public
    constructor Create(const AConnectionInfo: IioConnectionInfo);
    function IsDBConnection: Boolean;
    function IsHttpConnection: Boolean;
//    function AsDBConnection: IioConnectionDB; virtual;
//    function AsHttpConnection: IioConnectionHttp; virtual;
    function GetConnectionInfo: IioConnectionInfo;
    function InTransaction: Boolean; virtual; abstract;
    procedure StartTransaction;
    procedure Commit;
    procedure Rollback;
  end;


implementation

uses
  System.SysUtils,
  iORM.DB.ConnectionInfo.Interfaces,
  iORM.Http.ConnectionInfo.Interfaces,
  iORM.DB.Factory

  ;


{ TioConnectionSqLite }

//function TioConnectionBase.AsDBConnection: IioConnectionDB;
//begin
//  if not Self.IsDBConnection then
//    raise EioException.Create(Self.ClassName + '.AsDBConnection: Operation not allowed by this connection type.');
//end;
//
//function TioConnectionBase.AsHttpConnection: IioConnectionHttp;
//begin
//  if not Self.IsHttpConnection then
//    raise EioException.Create(Self.ClassName + '.AsHttpConnection: Operation not allowed by this connection type.');
//end;

procedure TioConnectionBase.Commit;
begin
  inherited;
  Dec(FTransactionCounter);
  if FTransactionCounter > 0 then Exit;
  DoCommitTransaction;
  // Free connection if needed (if not persistent)
  if not FConnectionInfo.Persistent then
    TioDBFactory.ConnectionContainer.FreeConnection(Self);
end;

constructor TioConnectionBase.Create(const AConnectionInfo: IioConnectionInfo);
begin
  inherited Create;
  FConnectionInfo := AConnectionInfo;
  FTransactionCounter := 0;
end;

function TioConnectionBase.GetConnectionInfo: IioConnectionInfo;
begin
  Result := FConnectionInfo;
end;

function TioConnectionBase.IsDBConnection: Boolean;
begin
  Result := Supports(FConnectionInfo, IioDBConnectionInfo); // (FConnectionInfo.ConnectionType <> TioConnectionType.ctHTML);
end;

function TioConnectionBase.IsHttpConnection: Boolean;
begin
  Result := Supports(FConnectionInfo, IioHTTPConnectionInfo); // (FConnectionInfo.ConnectionType = TioConnectionType.ctHTML);
end;

procedure TioConnectionBase.Rollback;
begin
  DoRollbackTransaction;
  FTransactionCounter := 0;
  // Free connection if needed (if not persistent)
  if not FConnectionInfo.Persistent then
    TioDBFactory.ConnectionContainer.FreeConnection(Self);
end;

procedure TioConnectionBase.StartTransaction;
begin
  inherited;
  if FTransactionCounter <= 0 then
  begin
    DoStartTransaction;
    FTransactionCounter := 0;
  end;
  inc(FTransactionCounter);
end;


end.
