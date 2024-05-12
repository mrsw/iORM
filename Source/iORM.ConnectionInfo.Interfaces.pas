unit iORM.ConnectionInfo.Interfaces;

interface

uses
  System.Classes,
  iORM.Strategy.Interfaces
  ;


type
  IioConnectionInfo = interface
    ['{05368F43-8543-4263-8AD9-1E2BB3C05EDF}']
    function GetConnectionName: string;
    function GetParams: TStrings;
    function GetPassword: string;
    function GetPersistent: Boolean;
    function GetStrategy: TioStrategyRef;
    function GetUserName: String;
    property ConnectionName: string read GetConnectionName;
    property Params: TStrings read GetParams;
    property Password: string read GetPassword;
    property Persistent: Boolean read GetPersistent;
    property Strategy: TioStrategyRef read GetStrategy;
    property UserName: String read GetUserName;
  end;

  // Interfaccia che contiene info sulla connessione e sull'utente correnti
  IioCurrentConnectionInfo = interface
    function GetCurrentConnectionName: String;
    function GetCurrentUserID: Integer;
    function GetCurrentUserName: String;
    procedure SetCurrentConnectionName(const Value: String);
    procedure SetCurrentUserID(const Value: Integer);
    procedure SetCurrentUserName(const Value: String);
    property CurrentConnectionName: String read GetCurrentConnectionName write SetCurrentConnectionName;
    property CurrentUserName: String read GetCurrentUserName write SetCurrentUserName;
    property CurrentUserID: Integer read GetCurrentUserID write SetCurrentUserID;
  end;

implementation

end.
