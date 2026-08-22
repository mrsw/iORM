unit iORM.ConnectionDef;

interface

uses
  System.Classes, iORM.CommonTypes, iORM.ConnectionInfo.Interfaces, iORM.SynchroStrategy.Interfaces;

type
  // Base class for all ConnectionDef components
  TioCustomConnectionDef = class(TComponent, IioSynchroStrategy_TargetConnectionDef)
  strict private
    FOnAfterRegister: TNotifyEvent;
    FOnBeforeRegister: TNotifyEvent;
    // Fields
    FAsDefault: Boolean;
    FIsRegistered: Boolean;
    FPersistent: Boolean;
    FSynchroStrategy_Client: IioSynchroStrategy_Client;
    function Get_Version: String;
    procedure SetAsDefault(const Value: Boolean);
    procedure SetSynchroStrategy_Client(const Value: IioSynchroStrategy_Client);
    procedure UpdateConnectionsAsDefault;  // Carlo Marona 2024-02-17
    // IioSynchroStrategy_TargetConnectionDef
    function GetName: String;
  private
    function GetConnectionName: string;
  protected
    function BuildConnectionName: string; virtual;
    function BuildConnectionInfo: IioConnectionInfo; virtual; abstract;
    function GetAccessLayerID: string; virtual;
    procedure DoAfterRegister;
    procedure DoBeforeRegister;
    procedure InitConnectionDef; virtual;
    procedure InternalRegisterConnectionDef; virtual;
    procedure Loaded; override;
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
    property SynchroStrategy_Client: IioSynchroStrategy_Client read FSynchroStrategy_Client write SetSynchroStrategy_Client;
  public
    constructor Create(AOwner: TComponent); override;

    procedure RegisterConnectionDef; virtual;
    // Properties
    property AccessLayerID: string read GetAccessLayerID;
    property AsDefault: Boolean read FAsDefault write SetAsDefault;
    property IsRegistered: Boolean read FIsRegistered;
    property Persistent: Boolean read FPersistent write FPersistent;
    property ConnectionName: string read GetConnectionName;
  published
    property _Version: String read Get_Version;
    // Events
    property OnAfterRegister: TNotifyEvent read FOnAfterRegister write FOnAfterRegister;
    property OnBeforeRegister: TNotifyEvent read FOnBeforeRegister write FOnBeforeRegister;
  end;

implementation

uses
  System.IOUtils,
  System.SysUtils,
  System.StrUtils,

  iORM.ConnectionContainer,
  iORM,
  iORM.DBBuilder.Factory;


{ TioCustomConnectionDef }

function TioCustomConnectionDef.BuildConnectionName: string;
begin
  Result := IfThen(Name = EmptyStr, IO_CONNECTIONDEF_DEFAULTNAME, Name);
end;

constructor TioCustomConnectionDef.Create(AOwner: TComponent);
begin
  inherited;

  FAsDefault := True;

  // Carlo Marona 2024-02-17
  // Set other connection defs AsDefault property to False, otherwise we last with 2 or more default connection defs
  if Assigned(AOwner) then
    UpdateConnectionsAsDefault;

  FIsRegistered := False;
  FPersistent := False;
  FSynchroStrategy_Client := nil;
end;

procedure TioCustomConnectionDef.DoAfterRegister;
begin
  if Assigned(FOnAfterRegister) then
    FOnAfterRegister(Self);
end;

procedure TioCustomConnectionDef.DoBeforeRegister;
begin
  if Assigned(FOnBeforeRegister) then
    FOnBeforeRegister(Self);
end;

function TioCustomConnectionDef.GetAccessLayerID: string;
begin
  Result := '';
end;

function TioCustomConnectionDef.GetConnectionName: string;
begin
  Result := BuildConnectionName;
end;

function TioCustomConnectionDef.GetName: String;
begin
  Result := Self.Name;
end;

function TioCustomConnectionDef.Get_Version: String;
begin
  Result := io.Version;
end;

procedure TioCustomConnectionDef.InitConnectionDef;
begin

end;

procedure TioCustomConnectionDef.InternalRegisterConnectionDef;
var
  LConnectionInfo: IioConnectionInfo;
begin
  LConnectionInfo := BuildConnectionInfo;
  LConnectionInfo.SynchroStrategy := FSynchroStrategy_Client;

  TioConnectionManager.RegisterConnectionDef(ConnectionName, LConnectionInfo);

  // Mark the connection as registered in the ConnectionManager
  FIsRegistered := True;
end;

procedure TioCustomConnectionDef.Loaded;
begin
  inherited;
  UpdateConnectionsAsDefault;
  // Register itself in the ConnectionManager if not already registered (byTioPrototypeBindSource)
  if (csDesigning in ComponentState) then
    Exit;
  if (not FIsRegistered) then
    RegisterConnectionDef;

  if AsDefault then
    TioConnectionManager.UseConnection(Self.Name);
end;

procedure TioCustomConnectionDef.Notification(AComponent: TComponent; Operation: TOperation);
var
  LSynchroStrategy_Client: IioSynchroStrategy_Client;
begin
  inherited Notification(AComponent, Operation);
  if (Operation = opRemove) and Supports(AComponent, IioSynchroStrategy_Client, LSynchroStrategy_Client) and (LSynchroStrategy_Client = FSynchroStrategy_Client) then
    SetSynchroStrategy_Client(nil);
end;

procedure TioCustomConnectionDef.RegisterConnectionDef;
begin
//  inherited;      // Why? This is a virtual method and doesn't exists in ancestor class - Carlo Marona 2024-01-13
  DoBeforeRegister;

  // Retrieve specific connectiondef and setup it
  InitConnectionDef;

  // Register connection into Connection Manager
  InternalRegisterConnectionDef;

  // Fire the OnAfterRegister event if implemented
  DoAfterRegister;
end;

procedure TioCustomConnectionDef.SetAsDefault(const Value: Boolean);
var
  I: Integer;
  LConnectionDef: TioCustomConnectionDef;
begin
  FAsDefault := Value;
  UpdateConnectionsAsDefault;       // Carlo Marona 2024-02-17

  // Carlo Marona 2024-02-17
  if FAsDefault and not((csDesigning in ComponentState) or (csLoading in ComponentState)) then
    // If not in design or load mode the
    // NB: Messo anche qui perch� venga impostata la connessione di default anche a runtime
    TioConnectionManager.UseConnection(Self.Name);
end;

procedure TioCustomConnectionDef.SetSynchroStrategy_Client(const Value: IioSynchroStrategy_Client);
begin
  if Value <> FSynchroStrategy_Client then
  begin
    if FSynchroStrategy_Client <> nil then
    begin
      FSynchroStrategy_Client.RemoveFreeNotification(Self);
      if FIsRegistered then
        TioConnectionManager.ClearConnectionInfoSynchroStrategy(ConnectionName);
    end;

    FSynchroStrategy_Client := Value;

    if FSynchroStrategy_Client <> nil then
      FSynchroStrategy_Client.FreeNotification(Self);
  end;
end;

procedure TioCustomConnectionDef.UpdateConnectionsAsDefault;
var
  I: Integer;
  LConnectionDef: TioCustomConnectionDef;
begin
  if AsDefault then
  begin
    // Carlo Marona 2024-02-17
    if Assigned(Owner) then
    begin
      // Uncheck previous default connection
      for I := 0 to Owner.ComponentCount - 1 do
      begin
        if (Owner.Components[I] is TioCustomConnectionDef) and (Owner.Components[I] <> Self) then
        begin
          LConnectionDef := TioCustomConnectionDef(Owner.Components[I]);
          LConnectionDef.AsDefault := False;
        end;
      end;
    end;
  end;
end;

end.
