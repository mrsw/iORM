unit iORM.ConnectionInfo;

interface

uses
  System.Classes,
  iORM.Strategy.Interfaces,
  iORM.ConnectionInfo.Interfaces

  ;


type
  TioConnectionInfo = class(TInterfacedObject, IioConnectionInfo)
  private
    FStrategy: TioStrategyRef;
    FConnectionName: String;
    FPassword: String;
    FPersistent: Boolean;
    FUserName: String;
    FParams: TStringList;
    function GetConnectionName: string;
    function GetPassword: string;
    function GetPersistent: Boolean;
    function GetStrategy: TioStrategyRef;
    function GetUserName: String;
    function GetParams: TStrings;
    procedure SetParams(const Value: TStrings);
    procedure SetPassword(const Value: string);
    procedure SetPersistent(const Value: Boolean);
    procedure SetUserName(const Value: String);
  public
    constructor Create(const AConnectionName: String; const APersistent: Boolean; const AStrategy: TioStrategyRef); reintroduce;
    destructor Destroy; override;
    property ConnectionName: string read GetConnectionName;
    property Params: TStrings read GetParams write SetParams;
    property Password: string read GetPassword write SetPassword;
    property Persistent: Boolean read GetPersistent write SetPersistent;
    property Strategy: TioStrategyRef read GetStrategy;
    property UserName: String read GetUserName write SetUserName;
  end;


implementation



{ TioConnectionInfo }

constructor TioConnectionInfo.Create(const AConnectionName: String; const APersistent: Boolean; const AStrategy: TioStrategyRef);
begin
  inherited Create;

  FParams := TStringList.Create;

  FConnectionName := AConnectionName;
  FPersistent := APersistent;
  // Completare Carlo
  FStrategy := AStrategy; //TioStrategyFactory.ConnectionTypeToStrategy(AConnectionType);  { TODO -oCarlo Marona : Check usage }
end;

destructor TioConnectionInfo.Destroy;
begin
  FParams.Free;

  inherited;
end;

function TioConnectionInfo.GetConnectionName: string;
begin
  Result := FConnectionName;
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

function TioConnectionInfo.GetStrategy: TioStrategyRef;
begin
  Result := FStrategy;
end;

function TioConnectionInfo.GetUserName: String;
begin
  Result := FUserName;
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

procedure TioConnectionInfo.SetUserName(const Value: String);
begin
  FUserName := Value;
end;


end.
