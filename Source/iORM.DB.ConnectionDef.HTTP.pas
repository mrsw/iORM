unit iORM.DB.ConnectionDef.HTTP;

interface

uses
  System.Classes,
  iORM.CommonTypes,
  iORM.ConnectionDef,
  iORM.ConnectionInfo.Interfaces

  ;


type
  // Class for http connection
  TioHttpConnectionDef = class(TioCustomConnectionDef)
  strict private
    // Fields
    FBaseURL: String;
    FPassword: String;
    FUserName: String;
  protected
    function BuildConnectionInfo: IioConnectionInfo; override;
  public
    constructor Create(AOwner: TComponent); override;
  published
    property AsDefault;
    property BaseURL: String read FBaseURL write FBaseURL;
    property Password: String read FPassword write FPassword;
    property Persistent default True;
    property UserName: String read FUserName write FUserName;
    property SynchroStrategy_Client;
  end;


implementation

uses
  iORM.ConnectionContainer,
  iORM.PersistenceStrategy.Http,
  iORM.Http.ConnectionInfo

  ;

{ TioHttpConnectionDef }

function TioHttpConnectionDef.BuildConnectionInfo: IioConnectionInfo;
var
  LConnectionInfo: TioHTTPConnectionInfo;
begin
  LConnectionInfo := TioHttpConnectionInfo.Create(ConnectionName, Persistent, BaseURL, TioPersistenceStrategyHttp);
  LConnectionInfo.UserName := UserName;
  LConnectionInfo.Password := Password;
  Result := LConnectionInfo;
end;

constructor TioHttpConnectionDef.Create(AOwner: TComponent);
begin
  inherited;
  Persistent := True;
end;

end.
