unit iORM.Connection.Interfaces;

interface

uses
  iORM.ConnectionInfo.Interfaces

  ;


type
  IioConnection = interface
    ['{FF5D54D7-7EBE-4E6E-830E-E091BA7AE929}']
    procedure Free;
    function IsDBConnection: Boolean;
    function IsHttpConnection: Boolean;
//    function AsDBConnection: IioConnectionDB;
//    function AsHttpConnection: IioConnectionHttp;
    function GetConnectionInfo: IioConnectionInfo;
    function InTransaction: Boolean;
    procedure StartTransaction;
    procedure Commit;
    procedure Rollback;
  end;

implementation

end.
