{
  ****************************************************************************
  *                                                                          *
  *           iORM - (interfaced ORM)                                        *
  *                                                                          *
  *           Copyright (C) 2015-2023 Maurizio Del Magno                     *
  *                                                                          *
  *           mauriziodm@levantesw.it                                        *
  *           mauriziodelmagno@gmail.com                                     *
  *           https://github.com/mauriziodm/iORM.git                         *
  *                                                                          *
  ****************************************************************************
  *                                                                          *
  * This file is part of iORM (Interfaced Object Relational Mapper).         *
  *                                                                          *
  * Licensed under the GNU Lesser General Public License, Version 3;         *
  *  you may not use this file except in compliance with the License.        *
  *                                                                          *
  * iORM is free software: you can redistribute it and/or modify             *
  * it under the terms of the GNU Lesser General Public License as published *
  * by the Free Software Foundation, either version 3 of the License, or     *
  * (at your option) any later version.                                      *
  *                                                                          *
  * iORM is distributed in the hope that it will be useful,                  *
  * but WITHOUT ANY WARRANTY; without even the implied warranty of           *
  * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the            *
  * GNU Lesser General Public License for more details.                      *
  *                                                                          *
  * You should have received a copy of the GNU Lesser General Public License *
  * along with iORM.  If not, see <http://www.gnu.org/licenses/>.            *
  *                                                                          *
  ****************************************************************************
}
unit iORM.DB.AccessLayer;

interface

uses
  System.Generics.Collections,

  iORM.DB.AccessLayer.Interfaces

  ;

type

  TioDBAccessLayerRegistry = class
  strict private
    class var FRegistry: TDictionary<string, IioDBAccessLayer>;
    class constructor Create;
    class destructor Destroy;
  public
    class procedure RegisterAccessLayer(const AAccessLayerID: string; const AAccessLayer: IioDBAccessLayer);
    class function GetAccessLayer(const AAccessLayerID: string): IioDBAccessLayer;
  end;

implementation

uses
  System.SysUtils,

  iORM.Exceptions

  ;

{ TioDBAccessLayerRegistry }

class constructor TioDBAccessLayerRegistry.Create;
begin
  FRegistry := TDictionary<string, IioDBAccessLayer>.Create;
end;

class destructor TioDBAccessLayerRegistry.Destroy;
begin
  FRegistry.Free;
end;

class function TioDBAccessLayerRegistry.GetAccessLayer(const AAccessLayerID: string): IioDBAccessLayer;
begin
  if not FRegistry.TryGetValue(AAccessLayerID, Result) then
    raise EioGenericException.Create(ClassName, 'GetAccessLayer', Format('AccessLayer "%s" not registered.', [AAccessLayerID]));
end;

class procedure TioDBAccessLayerRegistry.RegisterAccessLayer(const AAccessLayerID: string; const AAccessLayer: IioDBAccessLayer);
begin
  FRegistry.AddOrSetValue(AAccessLayerID, AAccessLayer);
end;

end.
