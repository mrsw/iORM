unit iORM.Http.ConnectionInfo.Interfaces;

interface

uses
  iORM.ConnectionInfo.Interfaces
  ;


type
  IioHTTPConnectionInfo = interface(IioConnectionInfo)
    ['{B1FF22C2-780C-401A-A251-272505F0782D}']
    function GetBaseURL: string;
    property BaseURL: string read GetBaseURL;
  end;

implementation

end.
