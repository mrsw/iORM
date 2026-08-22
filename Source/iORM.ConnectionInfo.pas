unit iORM.ConnectionInfo;

interface

uses
  System.Classes,
  iORM.PersistenceStrategy.Interfaces,
  iORM.SynchroStrategy.Interfaces,
  iORM.ConnectionInfo.Interfaces

  ;


type
  TioConnectionInfo = class(TInterfacedObject, IioConnectionInfo)
  private
    FStrategy: TioPersistenceStrategyRef;
    FSynchroStrategy: IioSynchroStrategy_Client;
    FAccessLayerID: string;
    FConnectionName: String;
    FPassword: String;
    FPersistent: Boolean;
    FUserName: String;
    FParams: TStringList;
    function GetAccessLayerID: string;
    procedure SetAccessLayerID(const Value: string);
    function GetConnectionName: string;
    function GetPassword: string;
    function GetPersistent: Boolean;
    function GetStrategy: TioPersistenceStrategyRef;
    function GetSynchroStrategy: IioSynchroStrategy_Client;
    function GetUserName: String;
    function GetParams: TStrings;
    procedure SetParams(const Value: TStrings);
    procedure SetPassword(const Value: string);
    procedure SetPersistent(const Value: Boolean);
    procedure SetSynchroStrategy(const Value: IioSynchroStrategy_Client);
    procedure SetUserName(const Value: String);
  public
    constructor Create(const AConnectionName: String; const APersistent: Boolean; const AStrategy: TioPersistenceStrategyRef); reintroduce;
    destructor Destroy; override;
    property AccessLayerID: string read GetAccessLayerID write SetAccessLayerID;
    property ConnectionName: string read GetConnectionName;
    property Params: TStrings read GetParams write SetParams;
    property Password: string read GetPassword write SetPassword;
    property Persistent: Boolean read GetPersistent write SetPersistent;
    property Strategy: TioPersistenceStrategyRef read GetStrategy;
    property SynchroStrategy: IioSynchroStrategy_Client read GetSynchroStrategy write SetSynchroStrategy;
    property UserName: String read GetUserName write SetUserName;
  end;


implementation



{ TioConnectionInfo }

constructor TioConnectionInfo.Create(const AConnectionName: String; const APersistent: Boolean; const AStrategy: TioPersistenceStrategyRef);
begin
  inherited Create;

  FParams := TStringList.Create;

  FConnectionName := AConnectionName;
  FPersistent := APersistent;
  FStrategy := AStrategy;
  FSynchroStrategy := nil;
end;

destructor TioConnectionInfo.Destroy;
begin
  FParams.Free;

  inherited;
end;

function TioConnectionInfo.GetAccessLayerID: string;
begin
  Result := FAccessLayerID;
end;

function TioConnectionInfo.GetConnectionName: string;
begin
  Result := FConnectionName;
end;

function TioConnectionInfo.GetSynchroStrategy: IioSynchroStrategy_Client;
begin
  Result := FSynchroStrategy;
end;

function TioConnectionInfo.GetParams: TStrings;
begin
  Result := FParams;
end;

function TioConnectionInfo.GetPassword: string;
begin
  Result := FPassword;
end;

function TioConnectionInfo.GetPersistent: Boolean;
begin
  Result := FPersistent;
end;

function TioConnectionInfo.GetStrategy: TioPersistenceStrategyRef;
begin
  Result := FStrategy;
end;

function TioConnectionInfo.GetUserName: String;
begin
  Result := FUserName;
end;

procedure TioConnectionInfo.SetAccessLayerID(const Value: string);
begin
  FAccessLayerID := Value;
end;

procedure TioConnectionInfo.SetParams(const Value: TStrings);
begin
  FParams.Assign(Value);
end;

procedure TioConnectionInfo.SetPassword(const Value: string);
begin
  FPassword := Value;
end;

procedure TioConnectionInfo.SetPersistent(const Value: Boolean);
begin
  FPersistent := Value;
end;

procedure TioConnectionInfo.SetSynchroStrategy(const Value: IioSynchroStrategy_Client);
begin
  FSynchroStrategy := Value;
end;

procedure TioConnectionInfo.SetUserName(const Value: String);
begin
  FUserName := Value;
end;


end.
