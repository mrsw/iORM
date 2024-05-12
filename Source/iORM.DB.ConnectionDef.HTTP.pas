unit iORM.DB.ConnectionDef.HTTP;

interface

uses
  System.Classes,
//  iORM.DB.Interfaces,
  iORM.CommonTypes,
//  iORM.DBBuilder.Interfaces,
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
    procedure InitConnectionDef; override;
  public
    constructor Create(AOwner: TComponent); override;
  published
    property AsDefault;
    property BaseURL: String read FBaseURL write FBaseURL;
    property Password: String read FPassword write FPassword;
    property Persistent default True;
    property UserName: String read FUserName write FUserName;
  end;


implementation

uses
  iORM.ConnectionContainer,
  iORM.Strategy.Http,
  iORM.Http.ConnectionInfo

  ;

{ TioHttpConnectionDef }

function TioHttpConnectionDef.BuildConnectionInfo: IioConnectionInfo;
var
  LConnectionInfo: TioHTTPConnectionInfo;
begin
  LConnectionInfo := TioHttpConnectionInfo.Create(ConnectionName, Persistent, BaseURL, TioStrategyHttp);
  LConnectionInfo.UserName := UserName;
  LConnectionInfo.Password := Password;
end;

constructor TioHttpConnectionDef.Create(AOwner: TComponent);
begin
  inherited;
  Persistent := True;
end;

procedure TioHttpConnectionDef.InitConnectionDef;
begin
  inherited;

  // Completare Carlo
//  TioConnectionManager.NewHttpConnection(BaseURL, AsDefault, Persistent, Name);
end;

end.
