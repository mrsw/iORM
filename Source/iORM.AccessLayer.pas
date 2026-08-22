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
unit iORM.AccessLayer;

interface

uses
  System.Generics.Collections,

  iORM.AccessLayer.Interfaces

  ;

type

  TioAccessLayerRegistry = class
  strict private
    class var FRegistry: TDictionary<string, IioAccessLayer>;
    class constructor Create;
    class destructor Destroy;
  public
    class procedure RegisterAccessLayer(const AAccessLayerID: string; const AAccessLayer: IioAccessLayer);
    class function GetAccessLayer(const AAccessLayerID: string): IioAccessLayer;
  end;

implementation

uses
  System.SysUtils,

  iORM.Exceptions

  ;

{ TioAccessLayerRegistry }

class constructor TioAccessLayerRegistry.Create;
begin
  FRegistry := TDictionary<string, IioAccessLayer>.Create;
end;

class destructor TioAccessLayerRegistry.Destroy;
begin
  FRegistry.Free;
end;

class function TioAccessLayerRegistry.GetAccessLayer(const AAccessLayerID: string): IioAccessLayer;
begin
  if not FRegistry.TryGetValue(AAccessLayerID, Result) then
    raise EioGenericException.Create(ClassName, 'GetAccessLayer', Format('AccessLayer "%s" not registered.', [AAccessLayerID]));
end;

class procedure TioAccessLayerRegistry.RegisterAccessLayer(const AAccessLayerID: string; const AAccessLayer: IioAccessLayer);
begin
  FRegistry.AddOrSetValue(AAccessLayerID, AAccessLayer);
end;

end.
