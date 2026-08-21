unit iORM.Http.ConnectionInfo;

interface

uses
  iORM.ConnectionInfo,
  iORM.Http.ConnectionInfo.Interfaces,
  iORM.PersistenceStrategy.Interfaces


  ;


type
  TioHTTPConnectionInfo = class(TioConnectionInfo, IioHTTPConnectionInfo)
  private
    FBaseURL: String;
    function GetBaseURL: string;
  public
    constructor Create(const AConnectionName: String; const APersistent: Boolean; ABaseURL: String; const AStrategy: TioPersistenceStrategyRef); reintroduce;

    property BaseURL: string read GetBaseURL;
  end;


implementation



{ TioHTTPConnectionInfo }

constructor TioHTTPConnectionInfo.Create(const AConnectionName: String; const APersistent: Boolean; ABaseURL: String;
  const AStrategy: TioPersistenceStrategyRef);
begin
  inherited Create(AConnectionName, APersistent, AStrategy);

  FBaseURL := ABaseURL;
end;

function TioHTTPConnectionInfo.GetBaseURL: string;
begin
  Result := FBaseURL;
end;

end.
